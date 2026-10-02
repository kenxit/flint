import SwiftUI

struct VoiceHUDOverlay: View {

    enum VoiceState {
        case idle
        case listening
        case processing
        case result
        case error
    }

    @State private var state: VoiceState = .idle
    @State private var transcript = ""
    @State private var response = ""
    @State private var shutdownCommandDetected = false

    var body: some View {

        VStack(spacing: 7) {

            if state != .idle {

                HStack(spacing: 6) {

                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                        .shadow(color: statusColor, radius: 6)

                    Text(statusText)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(statusColor)
                        .tracking(2)
                }

                if state == .listening && !transcript.isEmpty {
                    Text(transcript)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 200)
                }

                if state == .processing {
                    ProcessingDots()
                }

                if state == .result && !response.isEmpty {
                    Text(response)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 200, alignment: .leading)
                }

                if state == .error && !response.isEmpty {
                    Text(response)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.red.opacity(0.95))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 200)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            if state != .idle {
                RoundedRectangle(cornerRadius: 9)
                    .fill(Color.black.opacity(0.94))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(statusColor.opacity(0.65), lineWidth: 1)
                    }
                    .shadow(color: statusColor.opacity(0.25), radius: 12)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: state)

        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisClearVisibleContent
            )
        ) { _ in
            transcript = ""
            response = ""
            shutdownCommandDetected = false
            withAnimation {
                state = .idle
            }
        }

        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisShutdownCommand
            )
        ) { _ in
            shutdownCommandDetected = true
            transcript = ""
            response = ""
            withAnimation {
                state = .idle
            }
        }

        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisListeningStarted
            )
        ) { _ in
            SpeechManager.shared.stop()
            shutdownCommandDetected = false
            transcript = ""
            response = ""
            withAnimation {
                state = .listening
            }
        }

        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisTranscriptUpdated
            )
        ) { notification in
            if let text = notification.object as? String {
                transcript = text
            }
        }

        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisListeningStopped
            )
        ) { notification in

            if shutdownCommandDetected {
                shutdownCommandDetected = false
                transcript = ""
                response = ""
                withAnimation {
                    state = .idle
                }
                return
            }

            if StealthManager.shared.isActive {
                transcript = ""
                response = ""
                state = .idle
                return
            }

            if let text = notification.object as? String {
                transcript = text
            }

            let command =
                transcript.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

            guard !command.isEmpty else {
                withAnimation {
                    state = .idle
                }
                return
            }

            withAnimation {
                state = .processing
            }

            Task {
                do {
                    let answer =
                        try await AIManager.shared.ask(command)

                    guard !StealthManager.shared.isActive else {
                        transcript = ""
                        response = ""
                        state = .idle
                        return
                    }

                    response = answer

                    withAnimation {
                        state = .result
                    }

                    SpeechManager.shared.speak(answer)

                    print(
                        "JARVIS RESPONSE:",
                        answer
                    )

                } catch {
                    response = "AI connection error."

                    withAnimation {
                        state = .error
                    }

                    print(
                        "JARVIS AI ERROR:",
                        error.localizedDescription
                    )
                }

                try? await Task.sleep(
                    for: .seconds(12)
                )

                withAnimation {
                    state = .idle
                }
            }
        }
    }

    private var statusText: String {
        switch state {
        case .idle: return ""
        case .listening: return "LISTENING"
        case .processing: return "PROCESSING"
        case .result: return "JARVIS"
        case .error: return "ERROR"
        }
    }

    private var statusColor: Color {
        switch state {
        case .idle: return .clear
        case .listening: return .green
        case .processing: return .yellow
        case .result: return .green
        case .error: return .red
        }
    }
}

private struct ProcessingDots: View {

    @State private var activeDot = 0

    var body: some View {

        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(
                        Color.yellow.opacity(
                            activeDot == index ? 1 : 0.22
                        )
                    )
                    .frame(width: 4, height: 4)
                    .shadow(
                        color: .yellow,
                        radius: activeDot == index ? 4 : 0
                    )
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(
                    for: .milliseconds(220)
                )
                activeDot = (activeDot + 1) % 3
            }
        }
    }
}
