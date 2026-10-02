import Foundation
import Combine
import Speech
@preconcurrency import AVFoundation

extension Notification.Name {
    static let jarvisListeningStarted =
        Notification.Name("jarvisListeningStarted")

    static let jarvisListeningStopped =
        Notification.Name("jarvisListeningStopped")

    static let jarvisTranscriptUpdated =
        Notification.Name("jarvisTranscriptUpdated")
}

@MainActor
final class VoiceManager: ObservableObject {

    @Published var transcript: String = ""
    @Published var isListening: Bool = false
    @Published var permissionGranted: Bool = false

    private let speechRecognizer =
        SFSpeechRecognizer(
            locale: Locale(identifier: "en-US")
        )

    private let audioEngine =
        AVAudioEngine()

    private var recognitionRequest:
        SFSpeechAudioBufferRecognitionRequest?

    private var recognitionTask:
        SFSpeechRecognitionTask?

    private var settingsCancellables:
        Set<AnyCancellable> = []

    init() {

        print(
            "JARVIS: VoiceManager initialized"
        )

        observeVoiceSettings()
    }

    private func observeVoiceSettings() {

        JarvisSettings
            .shared
            .$microphoneEnabled
            .removeDuplicates()
            .sink { [weak self] enabled in

                guard let self else {
                    return
                }

                if !enabled,
                   self.isListening {

                    print(
                        "JARVIS: microphone disabled while listening - stopping"
                    )

                    self.stopListening()
                }
            }
            .store(
                in: &settingsCancellables
            )
    }

    func requestPermissions() {

        print(
            "JARVIS: requesting voice permissions"
        )

        Task {

            let speechStatus =
                await Self.requestSpeechPermission()

            let speechGranted =
                speechStatus == .authorized

            let micGranted =
                await AVAudioApplication
                    .requestRecordPermission()

            permissionGranted =
                speechGranted && micGranted

            print(
                "JARVIS permissions:",
                "speech =",
                speechGranted,
                "mic =",
                micGranted
            )
        }
    }

    nonisolated
    private static func requestSpeechPermission()
        async -> SFSpeechRecognizerAuthorizationStatus {

        await withCheckedContinuation {
            continuation in

            SFSpeechRecognizer
                .requestAuthorization {
                    status in

                    continuation.resume(
                        returning: status
                    )
                }
        }
    }

    nonisolated
    private static func installAudioTap(
        on inputNode: AVAudioInputNode,
        request: SFSpeechAudioBufferRecognitionRequest
    ) {

        let recordingFormat =
            inputNode.outputFormat(
                forBus: 0
            )

        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: recordingFormat
        ) { buffer, _ in

            request.append(buffer)
        }
    }

    func startListening() {

        let settings =
            JarvisSettings.shared

        guard
            settings.microphoneEnabled
        else {

            print(
                "JARVIS: microphone disabled for mode",
                settings.voiceMode.rawValue
            )

            return
        }

        guard permissionGranted else {

            print(
                "JARVIS: voice permissions not granted"
            )

            return
        }

        guard
            speechRecognizer?.isAvailable
                == true
        else {

            print(
                "JARVIS: speech recognizer unavailable"
            )

            return
        }

        guard !isListening else {
            return
        }

        stopListening()

        transcript = ""

        NotificationCenter.default.post(
            name: .jarvisTranscriptUpdated,
            object: ""
        )

        let request =
            SFSpeechAudioBufferRecognitionRequest()

        request.shouldReportPartialResults =
            true

        recognitionRequest =
            request

        let inputNode =
            audioEngine.inputNode

        Self.installAudioTap(
            on: inputNode,
            request: request
        )

        recognitionTask =
            speechRecognizer?
                .recognitionTask(
                    with: request
                ) { [weak self] result, error in

                    let text =
                        result?
                            .bestTranscription
                            .formattedString

                    let hasError =
                        error != nil

                    Task { @MainActor in

                        guard let self else {
                            return
                        }

                        if let text {

                            self.transcript = text

                            NotificationCenter.default.post(
                                name: .jarvisTranscriptUpdated,
                                object: text
                            )
                        }

                        if hasError {
                            self.stopListening()
                        }
                    }
                }

        do {

            audioEngine.prepare()

            try audioEngine.start()

            isListening = true

            NotificationCenter.default.post(
                name: .jarvisListeningStarted,
                object: nil
            )

            print(
                "JARVIS: microphone started // mode:",
                settings.voiceMode.rawValue
            )

        } catch {

            print(
                "JARVIS: audio engine error:",
                error
            )

            stopListening()
        }
    }

    func stopListening() {

        if audioEngine.isRunning {

            audioEngine.stop()

            audioEngine
                .inputNode
                .removeTap(
                    onBus: 0
                )
        }

        recognitionRequest?
            .endAudio()

        recognitionTask?
            .cancel()

        recognitionRequest = nil
        recognitionTask = nil

        if isListening {

            NotificationCenter.default.post(
                name: .jarvisListeningStopped,
                object: transcript
            )
        }

        isListening = false
    }
}
