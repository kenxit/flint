import SwiftUI
import AppKit

extension Notification.Name {

    static let jarvisShutdownCommand =
        Notification.Name(
            "jarvisShutdownCommand"
        )
}

@main
struct JARVISApp: App {

    @NSApplicationDelegateAdaptor(
        AppDelegate.self
    )
    var appDelegate

    var body: some Scene {

        Settings {
            EmptyView()
        }
    }
}


@MainActor
final class AppDelegate:
    NSObject,
    NSApplicationDelegate {

    private var hudWindow:
        HUDWindow?

    private var startupHUDWindow:
        StartupHUDWindow?

    private let voiceManager =
        VoiceManager()

    private var f5HotkeyManager:
        F5HotkeyManager?

    private var panicHotkeyManager:
        PanicHotkeyManager?

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {

        NSApp.setActivationPolicy(
            .accessory
        )

        // Separate cinematic startup HUD in the center of the screen.
        let startupWindow =
            StartupHUDWindow()

        startupHUDWindow =
            startupWindow

        startupWindow
            .showCinematic()

        // Start persistent system telemetry immediately with JARVIS,
        // even if the SYSTEM module is never opened.
        _ =
            SystemTelemetryStore
                .shared

        TTSProcessManager
            .shared
            .start()

        let window =
            HUDWindow()

        hudWindow =
            window

        window.orderFrontRegardless()

        let hotkeyManager =
            F5HotkeyManager()

        hotkeyManager.onPress = {
            [weak self] in

            guard let self else {
                return
            }

            guard
                !StealthManager
                    .shared
                    .isActive
            else {

                print(
                    "JARVIS: F5 ignored - panic stealth active"
                )

                return
            }

            print(
                "JARVIS: F5 DOWN - LISTENING"
            )

            self.voiceManager
                .startListening()
        }

        hotkeyManager.onRelease = {
            [weak self] in

            guard let self else {
                return
            }

            guard
                !StealthManager
                    .shared
                    .isActive
            else {
                return
            }

            print(
                "JARVIS: F5 UP - STOPPED"
            )

            let command =
                self.voiceManager
                    .transcript
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )

            if self.isShutdownCommand(
                command
            ) {

                NotificationCenter.default.post(
                    name: .jarvisShutdownCommand,
                    object: nil
                )

                self.voiceManager
                    .stopListening()

                print(
                    "JARVIS HEARD:",
                    command
                )

                self.performShutdownSequence()

                return
            }

            self.voiceManager
                .stopListening()

            print(
                "JARVIS HEARD:",
                command
            )
        }

        f5HotkeyManager =
            hotkeyManager

        // Global panic stealth:
        // Control + Option + Command + M
        panicHotkeyManager =
            PanicHotkeyManager()

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.0
        ) { [weak self] in

            self?.voiceManager
                .requestPermissions()
        }
    }

    private func isShutdownCommand(
        _ command: String
    ) -> Bool {

        let normalized =
            command
                .lowercased()
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

        let shutdownPhrases = [
            "goodnight jarvis",
            "good night jarvis",
            "bye jarvis",
            "goodbye jarvis",
            "see you jarvis",
            "see you later jarvis"
        ]

        return shutdownPhrases.contains {
            normalized.contains($0)
        }
    }

    private func performShutdownSequence() {

        print(
            "JARVIS: shutdown sequence initiated"
        )

        SpeechManager
            .shared
            .speak(
                "Goodnight. I'll be here when you need me."
            )

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.0
        ) {

            print(
                "JARVIS: HUD power-down"
            )

            NotificationCenter.default.post(
                name: .jarvisShutdownAnimation,
                object: nil
            )
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 4.0
        ) {

            print(
                "JARVIS: power off"
            )

            NSApp.terminate(nil)
        }
    }

    func applicationWillTerminate(
        _ notification: Notification
    ) {

        SpeechManager
            .shared
            .stop()

        TTSProcessManager
            .shared
            .stop()

        print(
            "JARVIS: shutdown complete"
        )
    }
}
