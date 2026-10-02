import Foundation
import Network
import IOKit.ps
import Darwin.Mach

@MainActor
final class SystemMonitor: ObservableObject {

    @Published var cpuUsage: Double = 0
    @Published var memoryUsage: Double = 0
    @Published var isOnline: Bool = false
    @Published var batteryLevel: Int = 0
    @Published var isCharging: Bool = false

    private let networkMonitor = NWPathMonitor()

    private let networkQueue = DispatchQueue(
        label: "JARVIS.NetworkMonitor"
    )

    private var refreshTask:
        Task<Void, Never>?

    private var previousTicks:
        [(user: UInt64, system: UInt64, nice: UInt64, idle: UInt64)] = []

    init() {

        startNetworkMonitoring()

        refresh()

        refreshTask =
            Task { @MainActor [weak self] in

                while !Task.isCancelled {

                    try? await Task.sleep(
                        for: .seconds(1)
                    )

                    if Task.isCancelled {
                        break
                    }

                    self?.refresh()
                }
            }
    }

    deinit {
        refreshTask?.cancel()
        networkMonitor.cancel()
    }

    // MARK: - PUBLIC SAMPLE

    /// Forces one fresh telemetry sample.
    /// The SYSTEM panel uses this so graph history is guaranteed
    /// to receive one real CPU/RAM sample every second.
    func sampleNow() {
        refresh()
    }

    // MARK: - REFRESH

    private func refresh() {

        cpuUsage = readCPUUsage()
        memoryUsage = readMemoryUsage()

        let battery = readBattery()

        batteryLevel = battery.level
        isCharging = battery.charging
    }

    // MARK: - NETWORK

    private func startNetworkMonitoring() {

        networkMonitor.pathUpdateHandler = {
            [weak self] path in

            let online =
                path.status == .satisfied

            Task { @MainActor in
                self?.isOnline = online
            }
        }

        networkMonitor.start(
            queue: networkQueue
        )
    }

    // MARK: - CPU

    private func readCPUUsage() -> Double {

        var cpuCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var cpuInfoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &cpuInfo,
            &cpuInfoCount
        )

        guard result == KERN_SUCCESS,
              let cpuInfo
        else {
            return cpuUsage
        }

        defer {

            let size =
                vm_size_t(cpuInfoCount)
                * vm_size_t(
                    MemoryLayout<integer_t>.stride
                )

            vm_deallocate(
                mach_task_self_,
                vm_address_t(
                    UInt(
                        bitPattern: cpuInfo
                    )
                ),
                size
            )
        }

        var currentTicks:
            [(user: UInt64, system: UInt64, nice: UInt64, idle: UInt64)] = []

        for cpu in 0..<Int(cpuCount) {

            let base =
                cpu * Int(CPU_STATE_MAX)

            let user =
                UInt64(
                    cpuInfo[
                        base + Int(CPU_STATE_USER)
                    ]
                )

            let system =
                UInt64(
                    cpuInfo[
                        base + Int(CPU_STATE_SYSTEM)
                    ]
                )

            let nice =
                UInt64(
                    cpuInfo[
                        base + Int(CPU_STATE_NICE)
                    ]
                )

            let idle =
                UInt64(
                    cpuInfo[
                        base + Int(CPU_STATE_IDLE)
                    ]
                )

            currentTicks.append(
                (
                    user: user,
                    system: system,
                    nice: nice,
                    idle: idle
                )
            )
        }

        guard previousTicks.count ==
                currentTicks.count
        else {

            previousTicks =
                currentTicks

            return cpuUsage
        }

        var usedDelta: UInt64 = 0
        var totalDelta: UInt64 = 0

        for index in 0..<currentTicks.count {

            let current =
                currentTicks[index]

            let previous =
                previousTicks[index]

            let userDelta =
                current.user >= previous.user
                ? current.user - previous.user
                : 0

            let systemDelta =
                current.system >= previous.system
                ? current.system - previous.system
                : 0

            let niceDelta =
                current.nice >= previous.nice
                ? current.nice - previous.nice
                : 0

            let idleDelta =
                current.idle >= previous.idle
                ? current.idle - previous.idle
                : 0

            let used =
                userDelta
                + systemDelta
                + niceDelta

            usedDelta += used

            totalDelta +=
                used
                + idleDelta
        }

        previousTicks =
            currentTicks

        guard totalDelta > 0 else {
            return cpuUsage
        }

        let usage =
            Double(usedDelta)
            / Double(totalDelta)
            * 100

        return min(
            max(
                usage,
                0
            ),
            100
        )
    }

    // MARK: - MEMORY

    private func readMemoryUsage() -> Double {

        var stats =
            vm_statistics64()

        var count =
            mach_msg_type_number_t(
                MemoryLayout<vm_statistics64_data_t>.size
                / MemoryLayout<integer_t>.size
            )

        let result =
            withUnsafeMutablePointer(
                to: &stats
            ) { pointer in

                pointer.withMemoryRebound(
                    to: integer_t.self,
                    capacity: Int(count)
                ) { rebound in

                    host_statistics64(
                        mach_host_self(),
                        HOST_VM_INFO64,
                        rebound,
                        &count
                    )
                }
            }

        guard result == KERN_SUCCESS else {
            return memoryUsage
        }

        var pageSize:
            vm_size_t = 0

        let pageResult =
            host_page_size(
                mach_host_self(),
                &pageSize
            )

        guard pageResult == KERN_SUCCESS else {
            return memoryUsage
        }

        let page =
            UInt64(pageSize)

        let active =
            UInt64(
                stats.active_count
            ) * page

        let wired =
            UInt64(
                stats.wire_count
            ) * page

        let compressed =
            UInt64(
                stats.compressor_page_count
            ) * page

        let used =
            active
            + wired
            + compressed

        let total =
            ProcessInfo
                .processInfo
                .physicalMemory

        guard total > 0 else {
            return memoryUsage
        }

        let percent =
            Double(used)
            / Double(total)
            * 100

        return min(
            max(
                percent,
                0
            ),
            100
        )
    }

    // MARK: - BATTERY

    private func readBattery()
        -> (
            level: Int,
            charging: Bool
        ) {

        guard let snapshot =
                IOPSCopyPowerSourcesInfo()?
                    .takeRetainedValue()
        else {
            return (
                batteryLevel,
                isCharging
            )
        }

        guard let sources =
                IOPSCopyPowerSourcesList(
                    snapshot
                )?
                    .takeRetainedValue()
                    as? [CFTypeRef]
        else {
            return (
                batteryLevel,
                isCharging
            )
        }

        for source in sources {

            guard let description =
                    IOPSGetPowerSourceDescription(
                        snapshot,
                        source
                    )?
                        .takeUnretainedValue()
                        as? [String: Any]
            else {
                continue
            }

            let current =
                description[
                    kIOPSCurrentCapacityKey
                ] as? Int ?? 0

            let maximum =
                description[
                    kIOPSMaxCapacityKey
                ] as? Int ?? 100

            var level =
                batteryLevel

            if maximum > 0 {

                level = Int(
                    (
                        Double(current)
                        / Double(maximum)
                    )
                    * 100
                )
            }

            let state =
                description[
                    kIOPSPowerSourceStateKey
                ] as? String

            let charging =
                state == kIOPSACPowerValue

            return (
                level,
                charging
            )
        }

        return (
            batteryLevel,
            isCharging
        )
    }
}
