import Foundation
import CoreGraphics
import Carbon.HIToolbox

@MainActor
final class F5HotkeyManager {
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var carbonHandler: EventHandlerRef?
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isDown = false

    private let hotKeyID = EventHotKeyID(
        signature: OSType(0x4A525653),
        id: 1
    )

    init() {
        installCarbonHandler()
        registerCarbonHotkey()
        installEventTap()
    }

    private func registerCarbonHotkey() {
        var hotKey: EventHotKeyRef?

        let status = RegisterEventHotKey(
            UInt32(kVK_F5),
            0,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKey
        )

        if status == noErr {
            hotKeyRef = hotKey
            print("JARVIS: F5 Carbon hotkey registered")
        } else {
            print("JARVIS: failed to register Carbon F5:", status)
        }
    }

    private func installCarbonHandler() {
        var eventTypes = [
            EventTypeSpec(
                eventClass: OSType(kEventClassKeyboard),
                eventKind: UInt32(kEventHotKeyPressed)
            ),
            EventTypeSpec(
                eventClass: OSType(kEventClassKeyboard),
                eventKind: UInt32(kEventHotKeyReleased)
            )
        ]

        let pointer = Unmanaged.passUnretained(self).toOpaque()

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else {
                    return noErr
                }

                let manager = Unmanaged<F5HotkeyManager>
                    .fromOpaque(userData)
                    .takeUnretainedValue()

                var eventID = EventHotKeyID()

                let parameterStatus = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &eventID
                )

                guard
                    parameterStatus == noErr,
                    eventID.signature == manager.hotKeyID.signature,
                    eventID.id == manager.hotKeyID.id
                else {
                    return noErr
                }

                // Carbon only claims F5 so macOS treats it as a real hotkey.
                // Physical down/up is handled by CGEventTap below.
                return noErr
            },
            eventTypes.count,
            &eventTypes,
            pointer,
            &carbonHandler
        )

        if status != noErr {
            print("JARVIS: failed to install Carbon F5 handler:", status)
        }
    }

    private func installEventTap() {
        let mask =
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.keyUp.rawValue)

        let pointer = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, userInfo in
                guard let userInfo else {
                    return Unmanaged.passUnretained(event)
                }

                let manager = Unmanaged<F5HotkeyManager>
                    .fromOpaque(userInfo)
                    .takeUnretainedValue()

                let keyCode = event.getIntegerValueField(
                    .keyboardEventKeycode
                )

                guard keyCode == Int64(kVK_F5) else {
                    return Unmanaged.passUnretained(event)
                }

                Task { @MainActor in
                    manager.handlePhysicalF5(type: type)
                }

                return Unmanaged.passUnretained(event)
            },
            userInfo: pointer
        ) else {
            print("JARVIS: F5 physical key monitor FAILED")
            print("JARVIS: Terminal needs Accessibility/Input Monitoring permission")
            return
        }

        eventTap = tap

        guard let source = CFMachPortCreateRunLoopSource(
            kCFAllocatorDefault,
            tap,
            0
        ) else {
            print("JARVIS: F5 event tap run-loop source FAILED")
            return
        }

        runLoopSource = source

        CFRunLoopAddSource(
            CFRunLoopGetMain(),
            source,
            .commonModes
        )

        CGEvent.tapEnable(tap: tap, enable: true)

        print("JARVIS: F5 physical key monitor registered")
    }

    private func handlePhysicalF5(type: CGEventType) {
        if type == .keyDown {
            guard !isDown else { return }

            isDown = true
            print("JARVIS: F5 PHYSICAL DOWN")
            onPress?()
            return
        }

        if type == .keyUp {
            guard isDown else { return }

            isDown = false
            print("JARVIS: F5 PHYSICAL UP")
            onRelease?()
        }
    }
}
