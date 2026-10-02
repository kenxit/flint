import Foundation
import Network

@MainActor
final class NetworkMonitor: ObservableObject {

    static let shared = NetworkMonitor()

    @Published private(set) var isOnline = true

    private let monitor = NWPathMonitor()
    private let queue =
        DispatchQueue(
            label: "jarvis.network.monitor"
        )

    private init() {

        monitor.pathUpdateHandler = {
            [weak self] path in

            let online =
                path.status == .satisfied

            Task { @MainActor in
                self?.isOnline = online
            }
        }

        monitor.start(
            queue: queue
        )
    }

    deinit {
        monitor.cancel()
    }
}
