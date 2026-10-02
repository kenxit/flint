import Foundation

extension Notification.Name {

    static let jarvisPanicStealth =
        Notification.Name(
            "jarvisPanicStealth"
        )

    static let jarvisPanicRestore =
        Notification.Name(
            "jarvisPanicRestore"
        )

    static let jarvisClearVisibleContent =
        Notification.Name(
            "jarvisClearVisibleContent"
        )
}

@MainActor
final class StealthManager:
    ObservableObject {

    static let shared =
        StealthManager()

    @Published private(set)
    var isActive = false

    private var previousVoiceOutput =
        true

    private var previousMicrophone =
        true

    private init() {}

    func toggle() {

        if isActive {
            restore()
        } else {
            activate()
        }
    }

    func activate() {

        guard !isActive else {
            return
        }

        let settings =
            JarvisSettings.shared

        previousVoiceOutput =
            settings.voiceOutputEnabled

        previousMicrophone =
            settings.microphoneEnabled

        isActive = true

        // Immediate silence.
        settings.voiceOutputEnabled =
            false

        settings.microphoneEnabled =
            false

        SpeechManager.shared.stop()

        NotificationCenter.default.post(
            name:
                .jarvisClearVisibleContent,
            object: nil
        )

        NotificationCenter.default.post(
            name:
                .jarvisPanicStealth,
            object: nil
        )

        print(
            "JARVIS: PANIC STEALTH ACTIVE"
        )
    }

    func restore() {

        guard isActive else {
            return
        }

        let settings =
            JarvisSettings.shared

        settings.voiceOutputEnabled =
            previousVoiceOutput

        settings.microphoneEnabled =
            previousMicrophone

        isActive = false

        NotificationCenter.default.post(
            name:
                .jarvisPanicRestore,
            object: nil
        )

        print(
            "JARVIS: PANIC STEALTH RELEASED"
        )
    }
}
