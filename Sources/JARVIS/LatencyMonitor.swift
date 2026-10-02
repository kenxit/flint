import Foundation

@MainActor
final class LatencyMonitor: ObservableObject {

    @Published var latencyMS: Int = 0
    @Published var isReachable: Bool = false

    private var timer: Timer?

    init() {

        Task {
            await measureLatency()
        }

        timer = Timer.scheduledTimer(
            withTimeInterval: 5.0,
            repeats: true
        ) { [weak self] _ in

            Task { @MainActor in
                await self?.measureLatency()
            }
        }
    }

    // MARK: - MEASURE

    private func measureLatency() async {

        guard let url = URL(
            string: "https://www.apple.com/library/test/success.html"
        ) else {
            return
        }

        var request = URLRequest(url: url)

        request.httpMethod = "HEAD"

        request.timeoutInterval = 4

        let start =
            ContinuousClock.now

        do {

            let (_, response) =
                try await URLSession.shared.data(
                    for: request
                )

            let end =
                ContinuousClock.now

            let duration =
                start.duration(
                    to: end
                )

            let components =
                duration.components

            let seconds =
                Double(
                    components.seconds
                )

            let attoseconds =
                Double(
                    components.attoseconds
                )

            let milliseconds =
                (
                    seconds
                    * 1000
                )
                +
                (
                    attoseconds
                    / 1_000_000_000_000_000
                )

            if let http =
                response as? HTTPURLResponse {

                isReachable =
                    (200...399)
                    .contains(
                        http.statusCode
                    )

            } else {

                isReachable = true
            }

            latencyMS =
                Int(
                    milliseconds
                        .rounded()
                )

        } catch {

            isReachable = false
            latencyMS = 0
        }
    }
}