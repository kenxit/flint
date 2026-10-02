import AppKit
import SwiftUI

extension Notification.Name {

    static let jarvisOpenVisionModule =
        Notification.Name(
            "jarvisOpenVisionModule"
        )

    static let jarvisSelectVisionModule =
        Notification.Name(
            "jarvisSelectVisionModule"
        )
}

@MainActor
final class LiveVisionFloatingWindow:
    NSObject,
    NSWindowDelegate,
    ObservableObject
{

    static let shared =
        LiveVisionFloatingWindow()

    private var panel: NSPanel?

    @Published private(set) var panelWidth: CGFloat = 450
    @Published private(set) var panelHeight: CGFloat = 132

    private let savedXKey =
        "jarvis.liveVisionWindow.x"

    private let savedYKey =
        "jarvis.liveVisionWindow.y"

    private let savedWidthKey =
        "jarvis.liveVisionWindow.width"

    private let savedHeightKey =
        "jarvis.liveVisionWindow.height"

    private let minWidth: CGFloat = 320
    private let maxWidth: CGFloat = 720

    private let minHeight: CGFloat = 100
    private let maxHeight: CGFloat = 260

    private override init() {
        super.init()
    }

    func show() {

        if panel == nil {
            createPanel()
        }

        restoreOrPositionPanel()
        panel?.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    func openVisionModule() {

        NotificationCenter.default.post(
            name: .jarvisOpenVisionModule,
            object: nil
        )
    }

    func makeSmaller() {

        resize(
            widthDelta: -50,
            heightDelta: -20
        )
    }

    func makeLarger() {

        resize(
            widthDelta: 50,
            heightDelta: 20
        )
    }

    private func resize(
        widthDelta: CGFloat,
        heightDelta: CGFloat
    ) {

        guard let panel else {
            return
        }

        let oldFrame =
            panel.frame

        let newWidth =
            min(
                max(
                    oldFrame.width
                    + widthDelta,
                    minWidth
                ),
                maxWidth
            )

        let newHeight =
            min(
                max(
                    oldFrame.height
                    + heightDelta,
                    minHeight
                ),
                maxHeight
            )

        let newFrame =
            NSRect(
                x:
                    oldFrame.midX
                    - newWidth / 2,
                y:
                    oldFrame.midY
                    - newHeight / 2,
                width: newWidth,
                height: newHeight
            )

        panelWidth = newWidth
        panelHeight = newHeight

        // Instant resize — no NSWindow animation.
        // The old animated resize made repeated +/- clicks feel laggy.
        panel.setFrame(
            newFrame,
            display: true,
            animate: false
        )

        saveFrame()
        keepPanelOnScreen()
    }

    private func createPanel() {

        let defaults =
            UserDefaults.standard

        let savedWidth =
            CGFloat(
                defaults.double(
                    forKey: savedWidthKey
                )
            )

        let savedHeight =
            CGFloat(
                defaults.double(
                    forKey: savedHeightKey
                )
            )

        let initialWidth =
            savedWidth > 0
            ? min(
                max(
                    savedWidth,
                    minWidth
                ),
                maxWidth
            )
            : 450

        let initialHeight =
            savedHeight > 0
            ? min(
                max(
                    savedHeight,
                    minHeight
                ),
                maxHeight
            )
            : 132

        panelWidth = initialWidth
        panelHeight = initialHeight

        let panel =
            NSPanel(
                contentRect:
                    NSRect(
                        origin: .zero,
                        size:
                            NSSize(
                                width: initialWidth,
                                height: initialHeight
                            )
                    ),
                styleMask: [
                    .borderless,
                    .nonactivatingPanel
                ],
                backing: .buffered,
                defer: false
            )

        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false

        panel.isMovableByWindowBackground = true
        panel.ignoresMouseEvents = false

        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary
        ]

        panel.delegate = self

        panel.contentView =
            NSHostingView(
                rootView:
                    LiveVisionHUDOverlay()
            )

        self.panel = panel
    }

    private func restoreOrPositionPanel() {

        guard
            let panel,
            let screen =
                NSScreen.main
                ?? NSScreen.screens.first
        else {
            return
        }

        let defaults =
            UserDefaults.standard

        if
            defaults.object(
                forKey: savedXKey
            ) != nil,
            defaults.object(
                forKey: savedYKey
            ) != nil
        {
            panel.setFrameOrigin(
                NSPoint(
                    x:
                        defaults.double(
                            forKey: savedXKey
                        ),
                    y:
                        defaults.double(
                            forKey: savedYKey
                        )
                )
            )

            keepPanelOnScreen()
            return
        }

        let visible =
            screen.visibleFrame

        panel.setFrameOrigin(
            NSPoint(
                x:
                    visible.midX
                    - panel.frame.width / 2,
                y:
                    visible.minY + 10
            )
        )
    }

    func windowDidMove(
        _ notification: Notification
    ) {
        saveFrame()
    }

    private func saveFrame() {

        guard let panel else {
            return
        }

        let defaults =
            UserDefaults.standard

        defaults.set(
            panel.frame.origin.x,
            forKey: savedXKey
        )

        defaults.set(
            panel.frame.origin.y,
            forKey: savedYKey
        )

        defaults.set(
            panel.frame.width,
            forKey: savedWidthKey
        )

        defaults.set(
            panel.frame.height,
            forKey: savedHeightKey
        )
    }

    private func keepPanelOnScreen() {

        guard
            let panel,
            let screen =
                panel.screen
                ?? NSScreen.main
                ?? NSScreen.screens.first
        else {
            return
        }

        let visible =
            screen.visibleFrame

        var origin =
            panel.frame.origin

        origin.x =
            min(
                max(
                    origin.x,
                    visible.minX
                ),
                visible.maxX
                - panel.frame.width
            )

        origin.y =
            min(
                max(
                    origin.y,
                    visible.minY
                ),
                visible.maxY
                - panel.frame.height
            )

        panel.setFrameOrigin(
            origin
        )
    }
}
