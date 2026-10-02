import Foundation

struct SystemTelemetrySample:
    Codable,
    Identifiable,
    Equatable {

    let id: UUID
    let timestamp: Date
    let cpu: Double
    let memory: Double

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        cpu: Double,
        memory: Double
    ) {
        self.id = id
        self.timestamp = timestamp
        self.cpu = cpu
        self.memory = memory
    }
}


enum SystemTelemetryRange:
    String,
    CaseIterable,
    Identifiable {

    case live = "LIVE"
    case fifteenMinutes = "15M"
    case oneHour = "1H"

    var id: String {
        rawValue
    }

    var duration: TimeInterval {
        switch self {
        case .live:
            return 45
        case .fifteenMinutes:
            return 15 * 60
        case .oneHour:
            return 60 * 60
        }
    }

    var bucketDuration: TimeInterval {
        switch self {
        case .live:
            return 1
        case .fifteenMinutes:
            return 15
        case .oneHour:
            return 60
        }
    }

    var bucketCount: Int {
        switch self {
        case .live:
            return 45
        case .fifteenMinutes:
            return 60
        case .oneHour:
            return 60
        }
    }

    var footerLabel: String {
        switch self {
        case .live:
            return "1 SEC SAMPLES"
        case .fifteenMinutes:
            return "15 SEC AVERAGES"
        case .oneHour:
            return "1 MIN AVERAGES"
        }
    }
}


struct SystemTelemetryBucket:
    Identifiable,
    Equatable {

    let id: Int
    let start: Date
    let end: Date
    let cpu: Double
    let memory: Double
    let sampleCount: Int

    var hasData: Bool {
        sampleCount > 0
    }
}


@MainActor
final class SystemTelemetryStore:
    ObservableObject {

    static let shared =
        SystemTelemetryStore()

    let monitor =
        SystemMonitor()

    @Published private(set) var samples:
        [SystemTelemetrySample] = []

    private var recorderTask:
        Task<Void, Never>?

    private var samplesSinceSave = 0

    // Enough raw history for the requested 1H view,
    // plus room to expand later without growing forever.
    private let retention:
        TimeInterval =
            6 * 60 * 60

    private init() {

        load()

        recorderTask =
            Task { @MainActor [weak self] in

                // Let CPU monitoring establish its first tick baseline.
                try? await Task.sleep(
                    for: .seconds(1)
                )

                while !Task.isCancelled {

                    guard let self else {
                        return
                    }

                    self.appendCurrentSample()

                    try? await Task.sleep(
                        for: .seconds(1)
                    )
                }
            }
    }

    func buckets(
        for range: SystemTelemetryRange,
        now: Date = Date()
    ) -> [SystemTelemetryBucket] {

        let count =
            range.bucketCount

        let width =
            range.bucketDuration

        let total =
            Double(count) * width

        let windowStart =
            now.addingTimeInterval(
                -total
            )

        var cpuSums =
            Array(
                repeating: 0.0,
                count: count
            )

        var memorySums =
            Array(
                repeating: 0.0,
                count: count
            )

        var counts =
            Array(
                repeating: 0,
                count: count
            )

        for sample in samples {

            guard
                sample.timestamp >= windowStart,
                sample.timestamp <= now
            else {
                continue
            }

            let elapsed =
                sample.timestamp
                    .timeIntervalSince(
                        windowStart
                    )

            var index =
                Int(
                    elapsed / width
                )

            if index >= count {
                index = count - 1
            }

            guard index >= 0 else {
                continue
            }

            cpuSums[index] +=
                sample.cpu

            memorySums[index] +=
                sample.memory

            counts[index] += 1
        }

        return (0..<count).map {
            index in

            let start =
                windowStart
                    .addingTimeInterval(
                        Double(index)
                        * width
                    )

            let end =
                start
                    .addingTimeInterval(
                        width
                    )

            let sampleCount =
                counts[index]

            let cpu =
                sampleCount > 0
                ? cpuSums[index]
                    / Double(sampleCount)
                : 0

            let memory =
                sampleCount > 0
                ? memorySums[index]
                    / Double(sampleCount)
                : 0

            return SystemTelemetryBucket(
                id: index,
                start: start,
                end: end,
                cpu: cpu,
                memory: memory,
                sampleCount: sampleCount
            )
        }
    }

    private func appendCurrentSample() {

        let sample =
            SystemTelemetrySample(
                cpu:
                    min(
                        max(
                            monitor.cpuUsage,
                            0
                        ),
                        100
                    ),
                memory:
                    min(
                        max(
                            monitor.memoryUsage,
                            0
                        ),
                        100
                    )
            )

        samples.append(
            sample
        )

        trimOldSamples()

        samplesSinceSave += 1

        if samplesSinceSave >= 30 {

            samplesSinceSave = 0
            save()
        }
    }

    private func trimOldSamples() {

        let cutoff =
            Date()
                .addingTimeInterval(
                    -retention
                )

        if let firstValid =
                samples.firstIndex(
                    where: {
                        $0.timestamp >= cutoff
                    }
                ) {

            if firstValid > 0 {
                samples.removeFirst(
                    firstValid
                )
            }

        } else if !samples.isEmpty {

            samples.removeAll(
                keepingCapacity: true
            )
        }
    }

    private func storageURL()
        -> URL? {

        let fileManager =
            FileManager.default

        guard let support =
                fileManager.urls(
                    for:
                        .applicationSupportDirectory,
                    in:
                        .userDomainMask
                )
                .first
        else {
            return nil
        }

        let directory =
            support
                .appendingPathComponent(
                    "JARVIS",
                    isDirectory: true
                )

        do {

            try fileManager
                .createDirectory(
                    at: directory,
                    withIntermediateDirectories:
                        true
                )

        } catch {

            print(
                "JARVIS TELEMETRY DIRECTORY ERROR:",
                error.localizedDescription
            )

            return nil
        }

        return directory
            .appendingPathComponent(
                "system_telemetry.json"
            )
    }

    private func save() {

        guard let url =
                storageURL()
        else {
            return
        }

        do {

            let data =
                try JSONEncoder()
                    .encode(
                        samples
                    )

            try data.write(
                to: url,
                options: .atomic
            )

        } catch {

            print(
                "JARVIS TELEMETRY SAVE ERROR:",
                error.localizedDescription
            )
        }
    }

    private func load() {

        guard let url =
                storageURL(),
              FileManager.default
                .fileExists(
                    atPath:
                        url.path
                )
        else {
            return
        }

        do {

            let data =
                try Data(
                    contentsOf: url
                )

            samples =
                try JSONDecoder()
                    .decode(
                        [SystemTelemetrySample].self,
                        from: data
                    )

            trimOldSamples()

        } catch {

            print(
                "JARVIS TELEMETRY LOAD ERROR:",
                error.localizedDescription
            )
        }
    }
}
