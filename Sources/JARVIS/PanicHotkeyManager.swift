import Foundation
import Carbon.HIToolbox

@MainActor
final class PanicHotkeyManager {

    private var hotKeyRef:
        EventHotKeyRef?

    private var eventHandler:
        EventHandlerRef?

    private let hotKeyID =
        EventHotKeyID(
            signature:
                OSType(0x504E4943), // PNIC
            id: 1
        )

    init() {

        installHandler()
        registerHotkey()
    }

    private func registerHotkey() {

        var hotKey:
            EventHotKeyRef?

        let modifiers =
            UInt32(
                controlKey
                | optionKey
                | cmdKey
            )

        let status =
            RegisterEventHotKey(
                UInt32(kVK_ANSI_M),
                modifiers,
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &hotKey
            )

        if status == noErr {

            hotKeyRef = hotKey

            print(
                "JARVIS: panic stealth hotkey registered"
            )

        } else {

            print(
                "JARVIS: panic hotkey error:",
                status
            )
        }
    }

    private func installHandler() {

        var eventType =
            EventTypeSpec(
                eventClass:
                    OSType(
                        kEventClassKeyboard
                    ),
                eventKind:
                    UInt32(
                        kEventHotKeyPressed
                    )
            )

        let pointer =
            Unmanaged
                .passUnretained(self)
                .toOpaque()

        InstallEventHandler(
            GetApplicationEventTarget(),

            { _, event, userData in

                guard
                    let event,
                    let userData
                else {
                    return noErr
                }

                let manager =
                    Unmanaged<
                        PanicHotkeyManager
                    >
                    .fromOpaque(userData)
                    .takeUnretainedValue()

                var eventID =
                    EventHotKeyID()

                GetEventParameter(
                    event,
                    EventParamName(
                        kEventParamDirectObject
                    ),
                    EventParamType(
                        typeEventHotKeyID
                    ),
                    nil,
                    MemoryLayout<
                        EventHotKeyID
                    >.size,
                    nil,
                    &eventID
                )

                guard
                    eventID.signature ==
                        manager
                            .hotKeyID
                            .signature,
                    eventID.id ==
                        manager
                            .hotKeyID
                            .id
                else {
                    return noErr
                }

                Task { @MainActor in

                    StealthManager
                        .shared
                        .toggle()
                }

                return noErr
            },

            1,
            &eventType,
            pointer,
            &eventHandler
        )
    }
}
