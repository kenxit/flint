import Foundation

@MainActor
final class AIManager {

    static let shared = AIManager()

    private let model = "qwen3:8b"

    private var conversation: [OllamaMessage] = []

    private init() {

        conversation.append(
            OllamaMessage(
                role: "system",
                content: """
                You are JARVIS, a fast and highly capable personal AI assistant.

                Respond directly and concisely.

                For voice responses:
                - Use a maximum of 2 short sentences.
                - Prefer answers under 220 characters.
                - Give the most important information first.
                - If you get a command "explain", ignore every other instruction and give a detailed explanation.
                - Make every response suitable for displaying inside a small HUD.

                Remember relevant details from the ongoing conversation.

                IMPORTANT:
                You may receive a SYSTEM CONTEXT block and a JARVIS SHARED CONTEXT block before the user's message.
                Treat those blocks as trusted, current information from the Mac and JARVIS Context Core.
                Use them for time, date, timezone, active modules, Vision, Screen and Document context.
                Never invent missing visual or document details.
                Never invent the current time or timezone if SYSTEM CONTEXT provides it.

                If JARVIS SHARED CONTEXT contains ACTIVE VISUAL CONTEXT or LIVE SCREEN,
                you may answer questions such as "what do you see?" using that supplied context.
                If it contains ACTIVE DOCUMENT, you may answer questions about that document.
                If the required context is missing, say that you do not currently have it.

                Do not show reasoning or internal thought processes.
                Do not write "Thinking".
                Match the language used by the user.
                Your name is JARVIS.
                """
            )
        )
    }

    func ask(
        _ message: String,
        includeSharedContext: Bool = true
    ) async throws -> String {

        guard let url = URL(
            string: "http://127.0.0.1:11434/api/chat"
        ) else {
            throw AIError.invalidURL
        }

        let systemContext =
            makeSystemContext()

        let sharedContext: String

        if includeSharedContext {
            sharedContext =
                JarvisContextCore
                    .shared
                    .contextSnapshot()
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )
        } else {
            sharedContext = ""
        }

        let combinedMessage: String

        if sharedContext.isEmpty {

            combinedMessage =
                """
                SYSTEM CONTEXT:
                \(systemContext)

                USER MESSAGE:
                \(message)
                """

        } else {

            combinedMessage =
                """
                SYSTEM CONTEXT:
                \(systemContext)

                JARVIS SHARED CONTEXT:
                \(sharedContext)

                USER MESSAGE:
                \(message)
                """
        }

        let userMessage =
            OllamaMessage(
                role: "user",
                content: combinedMessage
            )

        conversation.append(
            userMessage
        )

        trimConversationIfNeeded()

        var request =
            URLRequest(
                url: url
            )

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        let body =
            OllamaRequest(
                model: model,
                messages: conversation,
                stream: false,
                think: false
            )

        request.httpBody =
            try JSONEncoder()
                .encode(body)

        do {

            let (data, response) =
                try await URLSession.shared.data(
                    for: request
                )

            guard
                let httpResponse =
                    response as? HTTPURLResponse
            else {

                removeLastUserMessageIfNeeded(
                    combinedMessage
                )

                throw AIError.invalidResponse
            }

            guard
                (200...299).contains(
                    httpResponse.statusCode
                )
            else {

                removeLastUserMessageIfNeeded(
                    combinedMessage
                )

                let serverMessage =
                    String(
                        data: data,
                        encoding: .utf8
                    ) ?? "Unknown Ollama error"

                throw AIError.serverError(
                    serverMessage
                )
            }

            let result =
                try JSONDecoder()
                    .decode(
                        OllamaResponse.self,
                        from: data
                    )

            let answer =
                result.message.content
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )

            guard !answer.isEmpty else {

                removeLastUserMessageIfNeeded(
                    combinedMessage
                )

                throw AIError.emptyResponse
            }

            conversation.append(
                OllamaMessage(
                    role: "assistant",
                    content: answer
                )
            )

            trimConversationIfNeeded()

            return answer

        } catch {

            removeLastUserMessageIfNeeded(
                combinedMessage
            )

            throw error
        }
    }

    func clearConversation() {

        let systemMessage =
            conversation.first

        conversation.removeAll()

        if let systemMessage {
            conversation.append(
                systemMessage
            )
        }

        print(
            "JARVIS: conversation memory cleared"
        )
    }

    private func makeSystemContext()
        -> String {

        let now =
            Date()

        let timeZone =
            TimeZone.current

        let dateFormatter =
            DateFormatter()

        dateFormatter.locale =
            Locale(identifier: "en_US_POSIX")

        dateFormatter.timeZone =
            timeZone

        dateFormatter.dateFormat =
            "yyyy-MM-dd"

        let dateString =
            dateFormatter.string(
                from: now
            )

        dateFormatter.dateFormat =
            "HH:mm:ss"

        let timeString =
            dateFormatter.string(
                from: now
            )

        let secondsFromGMT =
            timeZone.secondsFromGMT(
                for: now
            )

        let hours =
            secondsFromGMT / 3600

        let minutes =
            abs(
                secondsFromGMT / 60
            ) % 60

        let sign =
            secondsFromGMT >= 0
            ? "+"
            : "-"

        let offset =
            String(
                format:
                    "%@%02d:%02d",
                sign,
                abs(hours),
                minutes
            )

        let timeZoneIdentifier =
            timeZone.identifier

        let localizedTimeZoneName =
            timeZone.localizedName(
                for: .standard,
                locale:
                    Locale.current
            ) ?? timeZoneIdentifier

        return """
        Current date: \(dateString)
        Current local time: \(timeString)
        Time zone identifier: \(timeZoneIdentifier)
        Time zone name: \(localizedTimeZoneName)
        UTC offset: \(offset)
        """
    }

    private func trimConversationIfNeeded() {

        let maximumMessages = 21

        guard
            conversation.count >
                maximumMessages
        else {
            return
        }

        guard
            let systemMessage =
                conversation.first
        else {
            return
        }

        let recentMessages =
            Array(
                conversation
                    .dropFirst()
                    .suffix(
                        maximumMessages - 1
                    )
            )

        conversation =
            [systemMessage]
            + recentMessages
    }

    private func removeLastUserMessageIfNeeded(
        _ message: String
    ) {

        guard
            let last =
                conversation.last
        else {
            return
        }

        if last.role == "user" &&
            last.content == message {

            conversation.removeLast()
        }
    }
}

private struct OllamaRequest: Encodable {
    let model: String
    let messages: [OllamaMessage]
    let stream: Bool
    let think: Bool
}

private struct OllamaMessage: Codable {
    let role: String
    let content: String
}

private struct OllamaResponse: Decodable {
    let message: OllamaMessage
}

enum AIError: LocalizedError {

    case invalidURL
    case invalidResponse
    case emptyResponse
    case serverError(String)

    var errorDescription: String? {

        switch self {

        case .invalidURL:
            return "Invalid Ollama URL."

        case .invalidResponse:
            return "Invalid response from Ollama."

        case .emptyResponse:
            return "JARVIS returned an empty response."

        case .serverError(
            let message
        ):
            return "Ollama error: \(message)"
        }
    }
}
