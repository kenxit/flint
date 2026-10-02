import AppKit
import SwiftUI

extension Notification.Name {

    static let jarvisExpandHUD =
        Notification.Name("JARVIS_EXPAND_HUD")

    static let jarvisCollapseHUD =
        Notification.Name("JARVIS_COLLAPSE_HUD")

    static let jarvisFullMode =
        Notification.Name("JARVIS_FULL_MODE")

    static let jarvisCompactMode =
        Notification.Name("JARVIS_COMPACT_MODE")

    static let jarvisStealthMode =
        Notification.Name("JARVIS_STEALTH_MODE")

    static let jarvisHUDEditLock =
        Notification.Name("JARVIS_HUD_EDIT_LOCK")

    static let jarvisHUDEditUnlock =
        Notification.Name("JARVIS_HUD_EDIT_UNLOCK")
}

final class HUDWindow: NSPanel {

    // MARK: - SIZES

    private let fullSize =
        NSSize(
            width: 260,
            height: 380
        )

    private let compactSize =
        NSSize(
            width: 160,
            height: 160
        )

    private let stealthSize =
        NSSize(
            width: 60,
            height: 60
        )

    private let expandedSize =
        NSSize(
            width: 900,
            height: 700
        )

    private var currentOrbSize =
        NSSize(
            width: 260,
            height: 380
        )

    private var isHUDExpanded = false
    private var isHUDEditLocked = false

    // Exact small-HUD frame before opening Extended.
    // Collapse restores this instead of calculating from Extended's center.
    private var frameBeforeExpandedHUD:
        NSRect?

    // MARK: - INIT

    init() {

        super.init(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: fullSize.width,
                height: fullSize.height
            ),
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false

        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true

        isMovableByWindowBackground = false
        becomesKeyOnlyIfNeeded = true

        level = .floating

        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary
        ]

        hidesOnDeactivate = false

        let hostingView =
            DraggableHostingView(
                rootView: OrbView()
            )

        hostingView.frame =
            NSRect(
                origin: .zero,
                size: fullSize
            )

        hostingView.autoresizingMask = [
            .width,
            .height
        ]

        contentView = hostingView

        // START POSITION

        if let screen = NSScreen.main {

            let frame =
                screen.visibleFrame

            setFrameOrigin(
                NSPoint(
                    x:
                        frame.maxX
                        - fullSize.width
                        - 20,

                    y:
                        frame.midY
                        - fullSize.height / 2
                )
            )
        }

        // COMMAND HUD

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(expandHUD),
            name: .jarvisExpandHUD,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(collapseHUD),
            name: .jarvisCollapseHUD,
            object: nil
        )

        // ORB MODES

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(setFullMode),
            name: .jarvisFullMode,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(setCompactMode),
            name: .jarvisCompactMode,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(setStealthMode),
            name: .jarvisStealthMode,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(lockHUDEditing),
            name: .jarvisHUDEditLock,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(unlockHUDEditing),
            name: .jarvisHUDEditUnlock,
            object: nil
        )
    }

    deinit {

        NotificationCenter.default
            .removeObserver(self)
    }

    // MARK: - COMMAND HUD

    @objc
    private func expandHUD() {

        guard !isHUDExpanded else {
            return
        }

        // Remember the exact position and size of the normal HUD.
        frameBeforeExpandedHUD =
            frame

        isHUDExpanded = true

        resizeWindow(
            to: expandedSize,
            duration: 0.46
        )
    }

    @objc
    private func collapseHUD() {

        guard isHUDExpanded else {
            return
        }

        isHUDExpanded = false

        let restoreFrame =
            frameBeforeExpandedHUD

        // Consume the saved frame now so the next Extended opening
        // stores a fresh position.
        frameBeforeExpandedHUD =
            nil

        // The SwiftUI layer starts folding first.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.06
        ) { [weak self] in

            guard let self else {
                return
            }

            if var restoreFrame {

                // Keep the currently selected HUD mode size.
                // Normally this is identical to the saved size, but this
                // also behaves correctly if FULL/COMPACT/STEALTH changed
                // while Extended was open.
                restoreFrame.size =
                    self.currentOrbSize

                restoreFrame =
                    self.clampedFrameToVisibleScreen(
                        restoreFrame
                    )

                self.animateWindow(
                    to: restoreFrame,
                    duration: 0.48
                )

            } else {

                // Safe fallback for any unusual state where Extended
                // existed without a saved normal-HUD frame.
                self.resizeWindow(
                    to: self.currentOrbSize,
                    duration: 0.48
                )
            }
        }
    }


    // MARK: - FULL

    @objc
    private func setFullMode() {

        currentOrbSize =
            fullSize

        guard !isHUDExpanded else {
            return
        }

        resizeWindow(
            to: fullSize,
            duration: 0.32
        )
    }

    // MARK: - COMPACT

    @objc
    private func setCompactMode() {

        currentOrbSize =
            compactSize

        guard !isHUDExpanded else {
            return
        }

        resizeWindow(
            to: compactSize,
            duration: 0.32
        )
    }

    // MARK: - STEALTH

    @objc
    private func setStealthMode() {

        currentOrbSize =
            stealthSize

        guard !isHUDExpanded else {
            return
        }

        resizeWindow(
            to: stealthSize,
            duration: 0.32
        )
    }

    // MARK: - HUD EDIT LOCK

    @objc
    private func lockHUDEditing() {
        isHUDEditLocked = true

        if let hostingView =
            contentView as? DraggableHostingView<OrbView> {
            hostingView.windowDraggingEnabled = false
        }
    }

    @objc
    private func unlockHUDEditing() {
        isHUDEditLocked = false

        if let hostingView =
            contentView as? DraggableHostingView<OrbView> {
            hostingView.windowDraggingEnabled = true
        }
    }


    // MARK: - RESIZE

    private func resizeWindow(
        to newSize: NSSize,
        duration: TimeInterval
    ) {

        let oldFrame =
            frame

        /*
         Zachowujemy środek HUD-a.

         Dzięki temu:
         FULL -> COMPACT -> STEALTH

         nie teleportuje elementu
         w losowe miejsce.
        */

        let center =
            NSPoint(
                x: oldFrame.midX,
                y: oldFrame.midY
            )

        var newOrigin =
            NSPoint(
                x:
                    center.x
                    - newSize.width / 2,

                y:
                    center.y
                    - newSize.height / 2
            )

        // PILNUJEMY EKRANU

        if let targetScreen =
            screen ?? NSScreen.main {

            let visible =
                targetScreen.visibleFrame

            newOrigin.x =
                max(
                    visible.minX,
                    min(
                        newOrigin.x,
                        visible.maxX
                        - newSize.width
                    )
                )

            newOrigin.y =
                max(
                    visible.minY,
                    min(
                        newOrigin.y,
                        visible.maxY
                        - newSize.height
                    )
                )
        }

        let newFrame =
            NSRect(
                origin: newOrigin,
                size: newSize
            )

        NSAnimationContext.runAnimationGroup {
            context in

            context.duration =
                duration

            context.timingFunction =
                CAMediaTimingFunction(
                    controlPoints:
                        0.22,
                        0.80,
                        0.22,
                        1.00
                )

            animator().setFrame(
                newFrame,
                display: true
            )
        }
    }

    private func clampedFrameToVisibleScreen(
        _ targetFrame: NSRect
    ) -> NSRect {

        var result =
            targetFrame

        let targetScreen =
            NSScreen.screens.first {
                NSIntersectsRect(
                    $0.visibleFrame,
                    targetFrame
                )
            }
            ?? screen
            ?? NSScreen.main

        guard let targetScreen else {
            return result
        }

        let visible =
            targetScreen.visibleFrame

        result.origin.x =
            max(
                visible.minX,
                min(
                    result.origin.x,
                    visible.maxX
                    - result.width
                )
            )

        result.origin.y =
            max(
                visible.minY,
                min(
                    result.origin.y,
                    visible.maxY
                    - result.height
                )
            )

        return result
    }

    private func animateWindow(
        to newFrame: NSRect,
        duration: TimeInterval
    ) {

        NSAnimationContext.runAnimationGroup {
            context in

            context.duration =
                duration

            context.timingFunction =
                CAMediaTimingFunction(
                    controlPoints:
                        0.22,
                        0.80,
                        0.22,
                        1.00
                )

            animator().setFrame(
                newFrame,
                display: true
            )
        }
    }


    // MARK: - WINDOW BEHAVIOUR

    override var canBecomeKey: Bool {
        true
    }

    override var canBecomeMain: Bool {
        true
    }
}

// MARK: - DRAGGABLE HOSTING VIEW

final class DraggableHostingView<Content: View>:
    NSHostingView<Content> {

    private var dragStartMouseLocation:
        NSPoint?

    private var dragStartWindowOrigin:
        NSPoint?

    var windowDraggingEnabled = true

    override func acceptsFirstMouse(
        for event: NSEvent?
    ) -> Bool {
        true
    }

    override func mouseDown(
        with event: NSEvent
    ) {

        guard windowDraggingEnabled else {
            super.mouseDown(with: event)
            return
        }

        dragStartMouseLocation =
            NSEvent.mouseLocation

        dragStartWindowOrigin =
            window?.frame.origin

        super.mouseDown(
            with: event
        )
    }

    override func mouseDragged(
        with event: NSEvent
    ) {

        guard windowDraggingEnabled else {
            super.mouseDragged(with: event)
            return
        }

        guard
            let window,
            let startMouse =
                dragStartMouseLocation,
            let startOrigin =
                dragStartWindowOrigin
        else {
            return
        }

        let currentMouse =
            NSEvent.mouseLocation

        let deltaX =
            currentMouse.x
            - startMouse.x

        let deltaY =
            currentMouse.y
            - startMouse.y

        var newOrigin =
            NSPoint(
                x:
                    startOrigin.x
                    + deltaX,

                y:
                    startOrigin.y
                    + deltaY
            )

        /*
         Ekran, na którym aktualnie
         znajduje się JARVIS.
        */

        if let screen =
            window.screen
            ?? NSScreen.main {

            let visibleFrame =
                screen.visibleFrame

            /*
             LEWA / PRAWA GRANICA
            */

            newOrigin.x =
                max(
                    visibleFrame.minX,
                    min(
                        newOrigin.x,
                        visibleFrame.maxX
                        - window.frame.width
                    )
                )

            /*
             DOLNA / GÓRNA GRANICA
            */

            newOrigin.y =
                max(
                    visibleFrame.minY,
                    min(
                        newOrigin.y,
                        visibleFrame.maxY
                        - window.frame.height
                    )
                )
        }

        window.setFrameOrigin(
            newOrigin
        )
    }

    override func mouseUp(
        with event: NSEvent
    ) {

        dragStartMouseLocation =
            nil

        dragStartWindowOrigin =
            nil

        super.mouseUp(
            with: event
        )
    }
}