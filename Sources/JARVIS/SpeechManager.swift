import Foundation

@MainActor
final class SpeechManager {

    static let shared =
        SpeechManager()

    private var currentTask:
        Task<Void, Never>?

    private init() {}

    func speak(
        _ text: String
    ) {

        guard
            JarvisSettings
                .shared
                .voiceOutputEnabled
        else {

            print(
                "JARVIS TTS: voice output disabled"
            )

            return
        }

        let cleanedText =
            text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !cleanedText.isEmpty else {
            return
        }

        currentTask?.cancel()

        currentTask = Task {

            do {

                guard let url = URL(
                    string:
                        "http://127.0.0.1:8765/speak"
                ) else {
                    return
                }

                var request =
                    URLRequest(url: url)

                request.httpMethod = "POST"

                request.setValue(
                    "application/json",
                    forHTTPHeaderField:
                        "Content-Type"
                )

                let body =
                    TTSRequest(
                        text: cleanedText
                    )

                request.httpBody =
                    try JSONEncoder()
                        .encode(body)

                let (_, response) =
                    try await
                        URLSession.shared.data(
                            for: request
                        )

                guard
                    let httpResponse =
                        response
                            as? HTTPURLResponse
                else {

                    print(
                        "JARVIS TTS: invalid response"
                    )

                    return
                }

                guard
                    (200...299).contains(
                        httpResponse.statusCode
                    )
                else {

                    print(
                        "JARVIS TTS: server error",
                        httpResponse.statusCode
                    )

                    return
                }

                print(
                    "JARVIS TTS: speech complete"
                )

            } catch {

                if Task.isCancelled {
                    return
                }

                print(
                    "JARVIS TTS ERROR:",
                    error.localizedDescription
                )
            }
        }
    }

    func stop() {

        currentTask?.cancel()
        currentTask = nil
    }
}

private struct TTSRequest:
    Encodable {

    let text: String
}
