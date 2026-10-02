import SwiftUI
import SceneKit
import AppKit

extension Notification.Name {
    static let jarvisShutdownAnimation =
        Notification.Name("jarvisShutdownAnimation")

    static let jarvisCollapseCommandHUDRequest =
        Notification.Name("jarvisCollapseCommandHUDRequest")
}

enum HUDMode {
    case full
    case compact
    case minimal
}

struct OrbView: View {

    @State private var mode: HUDMode = .compact
    @State private var commandHUDOpen = false
    @State private var commandHUDVisible = false
    @State private var modeBeforePanic: HUDMode = .compact
    @State private var commandHUDBeforePanic = false

    @State private var isBooting = true
    @State private var isShuttingDown = false

    @State private var hudScale: CGFloat = 0.10
    @State private var hudOpacity: Double = 0.0

    @State private var coreOpacity: Double = 1.0
    @State private var coreScale: CGFloat = 0.10

    // Full -> Extended transition
    @State private var globeTransitionRotation = 0.0

    var body: some View {

        ZStack(alignment: .top) {

            // BASE HUD stays alive underneath the Extended HUD.
            // This removes the ugly "one view disappears, another pops in" effect.
            Group {

                Group {

                    switch mode {

                    case .full:

                        FullHUD(
                            transitionRotation:
                                globeTransitionRotation
                        )
                        .frame(
                            width: 230,
                            height: 230
                        )

                    case .compact:

                        CompactOrb()
                            .frame(
                                width: 160,
                                height: 160
                            )

                    case .minimal:

                        MinimalCore()
                            .frame(
                                width: 60,
                                height: 60
                            )
                    }
                }
                .contentShape(
                    Rectangle()
                )
                .gesture(
                    TapGesture(count: 2)
                        .exclusively(
                            before:
                                TapGesture(count: 1)
                        )
                        .onEnded { result in

                            switch result {

                            case .first:
                                changeMode()

                            case .second:
                                openCommandHUD()
                            }
                        }
                )

                if mode == .full {

                    VoiceHUDOverlay()
                        .allowsHitTesting(false)
                        .padding(.top, 238)
                }
            }
            .scaleEffect(
                commandHUDVisible
                ? 0.76
                : 1.0
            )
            .opacity(
                commandHUDVisible
                ? 0.0
                : 1.0
            )
            .blur(
                radius:
                    commandHUDVisible
                    ? 8
                    : 0
            )
            .allowsHitTesting(
                !commandHUDVisible
            )
            // Once Extended is fully visible, make the base HUD non-rendering
            // without using SwiftUI's parameterless .hidden() modifier.
            .opacity(
                commandHUDVisible
                ? 0.0
                : 1.0
            )

            // EXTENDED HUD overlays the Full HUD and folds into the center on close.
            if commandHUDOpen {

                CommandHUD(
                    isOpen:
                        Binding(
                            get: {
                                commandHUDOpen
                            },
                            set: { newValue in

                                if newValue {
                                    commandHUDOpen = true
                                } else {
                                    closeCommandHUD()
                                }
                            }
                        )
                )
                .frame(
                    width: 900,
                    height: 700
                )
                .scaleEffect(
                    x:
                        commandHUDVisible
                        ? 1.0
                        : 0.08,
                    y:
                        commandHUDVisible
                        ? 1.0
                        : 0.90,
                    anchor: .center
                )
                .opacity(
                    commandHUDVisible
                    ? 1.0
                    : 0.0
                )
                .blur(
                    radius:
                        commandHUDVisible
                        ? 0
                        : 7
                )
                .allowsHitTesting(
                    commandHUDVisible
                )
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisOpenVisionModule
            )
        ) { _ in

            JarvisModuleWindowManager.shared.open(
                .vision
            )

            if commandHUDOpen {
                closeCommandHUD()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisCollapseCommandHUDRequest
            )
        ) { _ in

            closeCommandHUD()
        }
        .overlay {

            if isBooting || isShuttingDown {

                ZStack {

                    Circle()
                        .fill(
                            Color.green.opacity(
                                0.30 * coreOpacity
                            )
                        )
                        .frame(width: 62, height: 62)
                        .blur(radius: 18)
                        .scaleEffect(coreScale)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 10, height: 10)
                        .shadow(color: .white, radius: 10)
                        .shadow(color: .green, radius: 22)
                        .scaleEffect(coreScale)
                        .opacity(coreOpacity)
                }
                .allowsHitTesting(false)
            }
        }
        .scaleEffect(hudScale)
        .opacity(hudOpacity)
        .allowsHitTesting(
            !isBooting && !isShuttingDown
        )
        .onAppear {
            beginStartupAnimation()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisShutdownAnimation
            )
        ) { _ in
            beginShutdownAnimation()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisPanicStealth
            )
        ) { _ in
            enterPanicStealth()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisPanicRestore
            )
        ) { _ in
            leavePanicStealth()
        }
        .frame(
            width: currentWidth,
            height: currentHeight,
            alignment: .top
        )
    }

    private var currentWidth: CGFloat {

        if commandHUDOpen {
            return 900
        }

        switch mode {

        case .full:
            return 260

        case .compact:
            return 160

        case .minimal:
            return 60
        }
    }

    private var currentHeight: CGFloat {

        if commandHUDOpen {
            return 700
        }

        switch mode {

        case .full:
            return 380

        case .compact:
            return 160

        case .minimal:
            return 60
        }
    }

    private func enterPanicStealth() {

        guard !isShuttingDown else {
            return
        }

        modeBeforePanic =
            mode

        commandHUDBeforePanic =
            commandHUDOpen

        /*
         IMPORTANT:
         Extended HUD has a real 900x700 NSPanel state.
         Simply setting commandHUDOpen = false leaves HUDWindow
         thinking it is still expanded, which can make the small
         stealth core disappear / become impossible to reopen.

         Collapse AppKit + SwiftUI together first.
        */
        if commandHUDOpen {
            commandHUDVisible =
                false

            commandHUDOpen =
                false

            NotificationCenter.default.post(
                name:
                    .jarvisCollapseHUD,
                object: nil
            )
        }

        /*
         collapseHUD() marks the AppKit window as not-expanded
         synchronously. Stealth mode can now safely resize it to 60x60.
        */
        NotificationCenter.default.post(
            name:
                .jarvisStealthMode,
            object: nil
        )

        withAnimation(
            .spring(
                response: 0.28,
                dampingFraction: 0.88
            )
        ) {
            mode =
                .minimal
        }
    }

    private func leavePanicStealth() {

        let restoredMode =
            modeBeforePanic

        let restoreExtended =
            commandHUDBeforePanic

        commandHUDBeforePanic =
            false

        switch restoredMode {

        case .full:
            NotificationCenter.default.post(
                name:
                    .jarvisFullMode,
                object: nil
            )

        case .compact:
            NotificationCenter.default.post(
                name:
                    .jarvisCompactMode,
                object: nil
            )

        case .minimal:
            NotificationCenter.default.post(
                name:
                    .jarvisStealthMode,
                object: nil
            )
        }

        withAnimation(
            .spring(
                response: 0.34,
                dampingFraction: 0.82
            )
        ) {
            mode =
                restoredMode
        }

        /*
         If PANIC was triggered while Extended was open,
         restore the same state after the small HUD has
         physically resized back to its normal mode.
        */
        if restoreExtended {
            DispatchQueue.main.asyncAfter(
                deadline:
                    .now() + 0.38
            ) {
                openCommandHUD()
            }
        }
    }

    private func beginStartupAnimation() {

        isBooting = true
        isShuttingDown = false

        hudScale = 0.10
        hudOpacity = 0.0
        coreOpacity = 1.0
        coreScale = 0.10

        // Core ignition.
        withAnimation(
            .easeOut(duration: 0.35)
        ) {
            coreScale = 1.15
        }

        // Quick energy pulse.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.35
        ) {
            withAnimation(
                .easeInOut(duration: 0.25)
            ) {
                coreScale = 0.72
            }
        }

        // HUD assembles from the center.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.60
        ) {
            withAnimation(
                .spring(
                    response: 0.85,
                    dampingFraction: 0.72
                )
            ) {
                hudScale = 1.0
                hudOpacity = 1.0
                coreScale = 1.35
                coreOpacity = 0.36
            }
        }

        // Core disappears after the HUD is online.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.25
        ) {
            withAnimation(
                .easeOut(duration: 0.45)
            ) {
                coreOpacity = 0.0
                coreScale = 1.65
            }
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.75
        ) {
            isBooting = false
        }
    }

    private func beginShutdownAnimation() {

        guard !isShuttingDown else {
            return
        }

        isBooting = false
        isShuttingDown = true

        // If Extended HUD is open, fold it into the center first.
        if commandHUDOpen {

            withAnimation(
                .easeInOut(duration: 0.42)
            ) {
                commandHUDVisible = false
            }

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.32
            ) {
                commandHUDOpen = false

                NotificationCenter.default.post(
                    name: .jarvisCollapseHUD,
                    object: nil
                )
            }
        }

        coreOpacity = 0.0
        coreScale = 0.60

        // Stage 1: wake the shutdown core while the HUD starts dimming.
        withAnimation(
            .easeOut(duration: 0.40)
        ) {
            coreOpacity = 0.42
            coreScale = 1.10
            hudOpacity = 0.88
        }

        // Stage 2: smooth inward compression.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.34
        ) {
            withAnimation(
                .timingCurve(
                    0.42,
                    0.0,
                    0.20,
                    1.0,
                    duration: 0.90
                )
            ) {
                hudScale = 0.46
                hudOpacity = 0.34
                coreOpacity = 1.0
                coreScale = 0.92
            }
        }

        // Stage 3: almost everything disappears into the core.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.18
        ) {
            withAnimation(
                .easeInOut(duration: 0.48)
            ) {
                hudScale = 0.13
                hudOpacity = 0.05
                coreScale = 0.66
            }
        }

        // Stage 4: tiny energy pulse.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.62
        ) {
            withAnimation(
                .easeOut(duration: 0.20)
            ) {
                coreScale = 1.06
                coreOpacity = 1.0
            }
        }

        // Stage 5: power-off contraction.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.82
        ) {
            withAnimation(
                .timingCurve(
                    0.55,
                    0.0,
                    1.0,
                    0.45,
                    duration: 0.62
                )
            ) {
                hudScale = 0.04
                hudOpacity = 0.0
                coreScale = 0.015
                coreOpacity = 0.0
            }
        }
    }


    private func closeCommandHUD() {

        guard commandHUDOpen else {
            return
        }

        // Start the Extended fold.
        withAnimation(
            .timingCurve(
                0.30,
                0.0,
                0.55,
                1.0,
                duration: 0.46
            )
        ) {
            commandHUDVisible = false
        }

        // Rotate the globe back while Full HUD returns.
        withAnimation(
            .timingCurve(
                0.20,
                0.75,
                0.20,
                1.0,
                duration: 0.72
            )
        ) {
            globeTransitionRotation -= 360
        }

        // Tell AppKit to shrink immediately. HUDWindow performs its own tiny
        // 0.06 s lead-in before the real 0.48 s resize.
        NotificationCenter.default.post(
            name: .jarvisCollapseHUD,
            object: nil
        )

        // Keep the 900x700 SwiftUI layout alive until the physical NSPanel
        // has finished shrinking. Removing it too early was clipping the
        // top of Full HUD during Extended -> Full.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.58
        ) {
            commandHUDOpen = false
        }
    }

    private func openCommandHUD() {

        guard !commandHUDOpen else {
            return
        }

        NotificationCenter.default.post(
            name: .jarvisExpandHUD,
            object: nil
        )

        commandHUDVisible = false
        commandHUDOpen = true

        // Stage 1: the globe performs one fast full revolution.
        withAnimation(
            .timingCurve(
                0.16,
                0.76,
                0.22,
                1.0,
                duration: 0.72
            )
        ) {
            globeTransitionRotation += 360
        }

        // Stage 2: Extended HUD unfolds from the center while Full HUD recedes.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.08
        ) {
            withAnimation(
                .timingCurve(
                    0.18,
                    0.78,
                    0.20,
                    1.0,
                    duration: 0.64
                )
            ) {
                commandHUDVisible = true
            }
        }
    }


    private func changeMode() {

        let newMode: HUDMode

        switch mode {

        case .full:
            newMode = .compact

        case .compact:
            newMode = .minimal

        case .minimal:
            newMode = .full
        }

        switch newMode {

        case .full:

            NotificationCenter.default.post(
                name: .jarvisFullMode,
                object: nil
            )

        case .compact:

            NotificationCenter.default.post(
                name: .jarvisCompactMode,
                object: nil
            )

        case .minimal:

            NotificationCenter.default.post(
                name: .jarvisStealthMode,
                object: nil
            )
        }

        withAnimation(
            .spring(
                response: 0.42,
                dampingFraction: 0.78
            )
        ) {
            mode = newMode
        }
    }
}

// MARK: - FULL HUD

struct FullHUD: View {

    var transitionRotation:
        Double = 0

    var body: some View {
        ZStack {

            // Dark tactical backing: improves telemetry readability while
            // keeping the outer HUD transparent.
            Circle()
                .fill(
                    Color.black.opacity(0.90)
                )
                .frame(
                    width: 226,
                    height: 226
                )
                .shadow(
                    color: Color.black.opacity(0.95),
                    radius: 18
                )
                .allowsHitTesting(false)

            HologramGlobeView(
                transitionRotation:
                    transitionRotation
            )
            .frame(
                width: 230,
                height: 230
            )
            .allowsHitTesting(false)

            LiveTacticalHUDOverlay()
                .frame(
                    width: 230,
                    height: 230
                )
                .allowsHitTesting(false)
        }
        .transition(
            .scale(scale: 0.1)
            .combined(with: .opacity)
        )
    }
}

// MARK: - COMPACT

struct CompactOrb: View {

    @State private var pulse = false
    @State private var rotation = 0.0

    var body: some View {
        ZStack {

            Circle()
                .fill(
                    Color.black.opacity(0.96)
                )
                .frame(
                    width: 118,
                    height: 118
                )
                .shadow(
                    color: .green.opacity(0.18),
                    radius: 16
                )

            HologramGlobeView()
                .frame(
                    width: 100,
                    height: 100
                )
                .clipShape(Circle())
                .allowsHitTesting(false)

            Circle()
                .stroke(
                    Color.green.opacity(0.22),
                    lineWidth: 0.8
                )
                .frame(
                    width: 104,
                    height: 104
                )

            Circle()
                .trim(
                    from: 0.02,
                    to: 0.22
                )
                .stroke(
                    Color.green.opacity(0.85),
                    style: StrokeStyle(
                        lineWidth: 1.3,
                        lineCap: .round
                    )
                )
                .frame(
                    width: 112,
                    height: 112
                )
                .rotationEffect(
                    .degrees(rotation)
                )

            Circle()
                .trim(
                    from: 0.35,
                    to: 0.50
                )
                .stroke(
                    Color.green.opacity(0.35),
                    style: StrokeStyle(
                        lineWidth: 0.8,
                        lineCap: .round
                    )
                )
                .frame(
                    width: 112,
                    height: 112
                )
                .rotationEffect(
                    .degrees(-rotation * 0.65)
                )

            Circle()
                .trim(
                    from: 0.67,
                    to: 0.78
                )
                .stroke(
                    Color.green.opacity(0.55),
                    style: StrokeStyle(
                        lineWidth: 0.9,
                        lineCap: .round
                    )
                )
                .frame(
                    width: 112,
                    height: 112
                )
                .rotationEffect(
                    .degrees(rotation * 0.8)
                )

            CompactTicks()
                .frame(
                    width: 118,
                    height: 118
                )

            VStack {

                Spacer()

                HStack(spacing: 4) {

                    Circle()
                        .fill(Color.green)
                        .frame(
                            width: 3.5,
                            height: 3.5
                        )
                        .shadow(
                            color: .green,
                            radius: pulse ? 5 : 2
                        )

                    Text("JARVIS")
                        .font(
                            .system(
                                size: 6.5,
                                weight: .semibold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.9)
                        )

                    Text("//")
                        .font(
                            .system(
                                size: 5.5,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.3)
                        )

                    Text("ONLINE")
                        .font(
                            .system(
                                size: 5.8,
                                weight: .medium,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(
                                pulse ? 1 : 0.45
                            )
                        )
                }
            }
            .frame(
                width: 118,
                height: 145
            )
        }
        .frame(
            width: 160,
            height: 160
        )
        .allowsHitTesting(false)
        .transition(
            .scale(scale: 0.15)
            .combined(with: .opacity)
        )
        .onAppear {

            withAnimation(
                .linear(duration: 12)
                .repeatForever(
                    autoreverses: false
                )
            ) {
                rotation = 360
            }

            withAnimation(
                .easeInOut(duration: 1)
                .repeatForever(
                    autoreverses: true
                )
            ) {
                pulse = true
            }
        }
    }
}

struct CompactTicks: View {

    var body: some View {
        ZStack {

            ForEach(
                0..<36,
                id: \.self
            ) { index in

                Rectangle()
                    .fill(
                        Color.green.opacity(
                            index.isMultiple(of: 6)
                            ? 0.55
                            : 0.16
                        )
                    )
                    .frame(
                        width:
                            index.isMultiple(of: 6)
                            ? 1.2
                            : 0.5,

                        height:
                            index.isMultiple(of: 6)
                            ? 6
                            : 3
                    )
                    .offset(y: -57)
                    .rotationEffect(
                        .degrees(
                            Double(index) * 10
                        )
                    )
            }
        }
    }
}

// MARK: - MINIMAL

struct MinimalCore: View {

    @State private var pulse = false

    var body: some View {
        ZStack {

            Circle()
                .fill(
                    Color.black.opacity(0.98)
                )
                .frame(
                    width: 42,
                    height: 42
                )
                .shadow(
                    color: .black.opacity(0.8),
                    radius: 8
                )

            Circle()
                .stroke(
                    Color.green.opacity(0.22),
                    lineWidth: 0.8
                )
                .frame(
                    width: 35,
                    height: 35
                )

            Circle()
                .fill(
                    Color.green.opacity(
                        pulse ? 0.24 : 0.10
                    )
                )
                .frame(
                    width: pulse ? 34 : 20,
                    height: pulse ? 34 : 20
                )
                .blur(
                    radius: pulse ? 9 : 5
                )

            Circle()
                .fill(Color.white)
                .frame(
                    width: pulse ? 14 : 9,
                    height: pulse ? 14 : 9
                )
                .shadow(
                    color: .white,
                    radius: pulse ? 10 : 4
                )
                .shadow(
                    color: .green,
                    radius: pulse ? 18 : 8
                )
        }
        .allowsHitTesting(false)
        .transition(
            .scale(scale: 0.05)
            .combined(with: .opacity)
        )
        .onAppear {

            withAnimation(
                .easeInOut(duration: 1.5)
                .repeatForever(
                    autoreverses: true
                )
            ) {
                pulse = true
            }
        }
    }
}

// MARK: - HOLOGRAM GLOBE

struct HologramGlobeView: NSViewRepresentable {

    var transitionRotation:
        Double = 0

    final class Coordinator {

        var lastTransitionRotation:
            Double = 0
    }

    func makeCoordinator()
        -> Coordinator {

        Coordinator()
    }

    func makeNSView(
        context: Context
    ) -> SCNView {

        let view = SCNView()

        view.scene = createScene()
        view.backgroundColor = .clear
        view.allowsCameraControl = false
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 60
        view.isPlaying = true

        context.coordinator.lastTransitionRotation =
            transitionRotation

        return view
    }

    func updateNSView(
        _ nsView: SCNView,
        context: Context
    ) {

        nsView.isPlaying = true

        let previous =
            context.coordinator
                .lastTransitionRotation

        let delta =
            transitionRotation - previous

        guard abs(delta) > 0.01 else {
            return
        }

        context.coordinator.lastTransitionRotation =
            transitionRotation

        guard
            let transitionRoot =
                nsView.scene?
                    .rootNode
                    .childNode(
                        withName:
                            "jarvisTransitionRoot",
                        recursively:
                            true
                    )
        else {
            return
        }

        transitionRoot.removeAction(
            forKey:
                "jarvisTransitionSpin"
        )

        transitionRoot.runAction(
            .rotateBy(
                x: 0,
                y:
                    CGFloat(delta)
                    * CGFloat.pi
                    / 180,
                z: 0,
                duration: 0.72
            ),
            forKey:
                "jarvisTransitionSpin"
        )
    }

    private func createScene() -> SCNScene {

        let scene = SCNScene()

        // CAMERA

        let cameraNode = SCNNode()
        let camera = SCNCamera()

        camera.fieldOfView = 42
        camera.zNear = 0.1
        camera.zFar = 100

        cameraNode.camera = camera

        cameraNode.position =
            SCNVector3(
                0,
                0,
                6.2
            )

        scene.rootNode.addChildNode(
            cameraNode
        )

        // CINEMATIC LIGHTING
        // Gives the sphere actual depth instead of a flat "green sticker" look.
        let keyLightNode = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.color =
            NSColor(
                calibratedRed: 0.45,
                green: 1.0,
                blue: 0.55,
                alpha: 1.0
            )
        keyLight.intensity = 1150
        keyLightNode.light = keyLight
        keyLightNode.eulerAngles =
            SCNVector3(
                CGFloat(-0.55),
                CGFloat(-0.75),
                CGFloat(-0.20)
            )
        scene.rootNode.addChildNode(keyLightNode)

        let fillLightNode = SCNNode()
        let fillLight = SCNLight()
        fillLight.type = .ambient
        fillLight.color =
            NSColor(
                calibratedRed: 0.0,
                green: 0.22,
                blue: 0.035,
                alpha: 1.0
            )
        fillLight.intensity = 420
        fillLightNode.light = fillLight
        scene.rootNode.addChildNode(fillLightNode)

        // TRANSITION ROOT
        // This rotates inside SceneKit, so the globe is never clipped
        // by the SwiftUI/NSView frame during the 360-degree transition.

        let transitionRoot =
            SCNNode()

        transitionRoot.name =
            "jarvisTransitionRoot"

        scene.rootNode.addChildNode(
            transitionRoot
        )

        // HOLOGRAM ROOT

        let hologram = SCNNode()

        hologram.eulerAngles =
            SCNVector3(
                CGFloat(-0.12),
                0,
                CGFloat(-0.05)
            )

        transitionRoot.addChildNode(
            hologram
        )

        // EARTH ROOT

        let earth = SCNNode()

        hologram.addChildNode(
            earth
        )

        // BLACK BASE SPHERE

        let baseSphere =
            SCNSphere(
                radius: 1.265
            )

        baseSphere.segmentCount = 96

        let baseMaterial =
            SCNMaterial()

        baseMaterial.diffuse.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 0.012,
                blue: 0.003,
                alpha: 1.0
            )

        baseMaterial.lightingModel =
            .phong

        baseMaterial.specular.contents =
            NSColor(
                calibratedRed: 0.05,
                green: 0.30,
                blue: 0.07,
                alpha: 1.0
            )

        baseMaterial.shininess =
            0.22

        baseSphere.materials = [
            baseMaterial
        ]

        earth.addChildNode(
            SCNNode(
                geometry: baseSphere
            )
        )

        // WORLD MAP

        let mapSphere =
            SCNSphere(
                radius: 1.28
            )

        mapSphere.segmentCount = 128

        let mapMaterial =
            SCNMaterial()

        let texture =
            makeWorldTexture()

        mapMaterial.diffuse.contents =
            texture

        // Tint the white SVG land texture into JARVIS green.
        mapMaterial.multiply.contents =
            NSColor(
                calibratedRed: 0.015,
                green: 0.82,
                blue: 0.055,
                alpha: 1.0
            )

        // Important: don't emit the original white texture.
        // That was one reason the globe looked pale/white.
        mapMaterial.emission.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 0.34,
                blue: 0.025,
                alpha: 1.0
            )

        mapMaterial.emission.intensity =
            0.22

        mapMaterial.specular.contents =
            NSColor(
                calibratedRed: 0.08,
                green: 0.55,
                blue: 0.11,
                alpha: 1.0
            )

        mapMaterial.shininess =
            0.18

        mapMaterial.lightingModel =
            .phong

        mapMaterial.isDoubleSided =
            true

        mapSphere.materials = [
            mapMaterial
        ]

        earth.addChildNode(
            SCNNode(
                geometry: mapSphere
            )
        )

        // CINEMATIC HOLOGRAPHIC ATMOSPHERE
        // Two very light additive shells give the globe a movie-like edge glow
        // without changing its geometry or transition animations.

        let atmosphereInner =
            SCNSphere(
                radius: 1.325
            )

        atmosphereInner.segmentCount = 128

        let atmosphereInnerMaterial =
            SCNMaterial()

        atmosphereInnerMaterial.diffuse.contents =
            NSColor.clear

        atmosphereInnerMaterial.emission.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 1.0,
                blue: 0.13,
                alpha: 1.0
            )

        atmosphereInnerMaterial.emission.intensity =
            0.08

        atmosphereInnerMaterial.transparency =
            0.07

        atmosphereInnerMaterial.blendMode =
            .add

        atmosphereInnerMaterial.lightingModel =
            .constant

        atmosphereInnerMaterial.isDoubleSided =
            true

        atmosphereInnerMaterial.writesToDepthBuffer =
            false

        atmosphereInner.materials = [
            atmosphereInnerMaterial
        ]

        let atmosphereInnerNode =
            SCNNode(
                geometry: atmosphereInner
            )

        earth.addChildNode(
            atmosphereInnerNode
        )

        let atmosphereOuter =
            SCNSphere(
                radius: 1.365
            )

        atmosphereOuter.segmentCount = 128

        let atmosphereOuterMaterial =
            SCNMaterial()

        atmosphereOuterMaterial.diffuse.contents =
            NSColor.clear

        atmosphereOuterMaterial.emission.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 0.95,
                blue: 0.16,
                alpha: 1.0
            )

        atmosphereOuterMaterial.emission.intensity =
            0.055

        atmosphereOuterMaterial.transparency =
            0.035

        atmosphereOuterMaterial.blendMode =
            .add

        atmosphereOuterMaterial.lightingModel =
            .constant

        atmosphereOuterMaterial.isDoubleSided =
            true

        atmosphereOuterMaterial.writesToDepthBuffer =
            false

        atmosphereOuter.materials = [
            atmosphereOuterMaterial
        ]

        let atmosphereOuterNode =
            SCNNode(
                geometry: atmosphereOuter
            )

        earth.addChildNode(
            atmosphereOuterNode
        )

        // GRID

        addGeoGrid(
            to: earth
        )

        // HOTSPOTS

        let hotspots:
            [(CGFloat, CGFloat)] = [

                (52.2, 21.0),
                (51.5, -0.1),
                (40.7, -74.0),
                (35.7, 139.7),

                (25.2, 55.3),
                (-33.9, 151.2),
                (1.35, 103.8),
                (37.8, -122.4),

                (19.4, -99.1),
                (-23.5, -46.6),
                (28.6, 77.2),
                (31.2, 121.5)
            ]

        for point in hotspots {

            addHotspot(
                parent: earth,
                latitude: point.0,
                longitude: point.1
            )
        }

        // CONNECTIONS

        addConnection(
            parent: earth,
            fromLatitude: 52.2,
            fromLongitude: 21,
            toLatitude: 40.7,
            toLongitude: -74
        )

        addConnection(
            parent: earth,
            fromLatitude: 52.2,
            fromLongitude: 21,
            toLatitude: 35.7,
            toLongitude: 139.7
        )

        addConnection(
            parent: earth,
            fromLatitude: 52.2,
            fromLongitude: 21,
            toLatitude: 25.2,
            toLongitude: 55.3
        )

        addConnection(
            parent: earth,
            fromLatitude: 51.5,
            fromLongitude: -0.1,
            toLatitude: 1.35,
            toLongitude: 103.8
        )

        addConnection(
            parent: earth,
            fromLatitude: 37.8,
            fromLongitude: -122.4,
            toLatitude: 35.7,
            toLongitude: 139.7
        )

        // ORBIT 1

        let orbit1 =
            makeRing(
                radius: 1.44,
                thickness: 0.0022,
                alpha: 0.10
            )

        orbit1.eulerAngles =
            SCNVector3(
                CGFloat.pi / 2.7,
                CGFloat.pi / 8,
                CGFloat.pi / 8
            )

        hologram.addChildNode(
            orbit1
        )

        orbit1.runAction(
            .repeatForever(
                .rotateBy(
                    x: 0,
                    y: CGFloat.pi * 2,
                    z: 0,
                    duration: 12
                )
            )
        )

        // ORBIT 2

        let orbit2 =
            makeRing(
                radius: 1.55,
                thickness: 0.0018,
                alpha: 0.055
            )

        orbit2.eulerAngles =
            SCNVector3(
                -CGFloat.pi / 4,
                CGFloat.pi / 7,
                CGFloat.pi / 5
            )

        hologram.addChildNode(
            orbit2
        )

        orbit2.runAction(
            .repeatForever(
                .rotateBy(
                    x: CGFloat.pi * 2,
                    y: 0,
                    z: 0,
                    duration: 18
                )
            )
        )

        // SATELLITES

        createSatellite(
            parent: hologram,
            orbitRadius: 1.45,
            duration: 5.2,
            tilt: 0.42
        )

        createSatellite(
            parent: hologram,
            orbitRadius: 1.55,
            duration: 7.4,
            tilt: -0.60
        )

        createSatellite(
            parent: hologram,
            orbitRadius: 1.50,
            duration: 9.4,
            tilt: 0.82
        )

        // EARTH ROTATION

        earth.runAction(
            .repeatForever(
                .rotateBy(
                    x: 0,
                    y: CGFloat.pi * 2,
                    z: 0,
                    duration: 31
                )
            )
        )

        return scene
    }

    // MARK: - WORLD TEXTURE

    private func makeWorldTexture()
        -> NSImage? {

        guard let url =
                Bundle.module.url(
                    forResource: "world",
                    withExtension: "svg"
                )
        else {
            return nil
        }

        guard let image =
                NSImage(
                    contentsOf: url
                )
        else {
            return nil
        }

        let size =
            NSSize(
                width: 2048,
                height: 1024
            )

        let output =
            NSImage(
                size: size
            )

        output.lockFocus()

        NSColor.black.setFill()

        NSBezierPath(
            rect: NSRect(
                origin: .zero,
                size: size
            )
        )
        .fill()

        image.draw(
            in: NSRect(
                origin: .zero,
                size: size
            ),
            from: .zero,
            operation: .sourceOver,
            fraction: 1
        )

        output.unlockFocus()

        return output
    }

    // MARK: - GEO GRID

    private func addGeoGrid(
        to earth: SCNNode
    ) {

        // LATITUDE

        for latitude in
            stride(
                from: -75,
                through: 75,
                by: 15
            ) {

            let lat =
                CGFloat(latitude)
                * CGFloat.pi
                / 180

            let radius:
                CGFloat = 1.302

            let ringRadius =
                radius
                * cos(lat)

            let y =
                radius
                * sin(lat)

            let torus =
                SCNTorus(
                    ringRadius: ringRadius,
                    pipeRadius: 0.0014
                )

            torus.ringSegmentCount =
                180

            torus.materials = [
                gridMaterial(
                    alpha: 0.055
                )
            ]

            let node =
                SCNNode(
                    geometry: torus
                )

            node.eulerAngles.x =
                CGFloat.pi / 2

            node.position.y =
                y

            earth.addChildNode(
                node
            )
        }

        // LONGITUDE

        for longitude in
            stride(
                from: 0,
                to: 180,
                by: 15
            ) {

            let torus =
                SCNTorus(
                    ringRadius: 1.302,
                    pipeRadius: 0.0012
                )

            torus.ringSegmentCount =
                180

            torus.materials = [
                gridMaterial(
                    alpha: 0.040
                )
            ]

            let node =
                SCNNode(
                    geometry: torus
                )

            node.eulerAngles =
                SCNVector3(
                    CGFloat.pi / 2,
                    CGFloat(longitude)
                    * CGFloat.pi
                    / 180,
                    0
                )

            earth.addChildNode(
                node
            )
        }
    }

    private func gridMaterial(
        alpha: CGFloat
    ) -> SCNMaterial {

        let material =
            SCNMaterial()

        let green =
            NSColor(
                calibratedRed: 0,
                green: 1,
                blue: 0.14,
                alpha: alpha
            )

        material.diffuse.contents =
            green

        material.emission.contents =
            green

        material.lightingModel =
            .constant

        return material
    }

    // MARK: - RINGS

    private func makeRing(
        radius: CGFloat,
        thickness: CGFloat,
        alpha: CGFloat
    ) -> SCNNode {

        let torus =
            SCNTorus(
                ringRadius: radius,
                pipeRadius: thickness
            )

        torus.ringSegmentCount =
            160

        let material =
            SCNMaterial()

        material.diffuse.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 0.72,
                blue: 0.08,
                alpha: alpha
            )

        material.emission.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 0.16,
                blue: 0.015,
                alpha: alpha
            )

        material.emission.intensity =
            0.12

        material.transparency =
            alpha

        material.blendMode =
            .alpha

        material.lightingModel =
            .constant

        torus.materials = [
            material
        ]

        return SCNNode(
            geometry: torus
        )
    }

    // MARK: - HOTSPOT

    private func addHotspot(
        parent: SCNNode,
        latitude: CGFloat,
        longitude: CGFloat
    ) {

        let position =
            globePosition(
                latitude: latitude,
                longitude: longitude,
                radius: 1.32
            )

        let sphere =
            SCNSphere(
                radius: 0.018
            )

        let material =
            SCNMaterial()

        material.diffuse.contents =
            NSColor(
                calibratedRed: 0.72,
                green: 1.0,
                blue: 0.78,
                alpha: 1.0
            )

        material.emission.contents =
            NSColor(
                calibratedRed: 0.0,
                green: 1.0,
                blue: 0.12,
                alpha: 1.0
            )

        material.lightingModel =
            .constant

        sphere.materials = [
            material
        ]

        let node =
            SCNNode(
                geometry: sphere
            )

        node.position =
            position

        parent.addChildNode(
            node
        )

        node.runAction(
            .repeatForever(
                .sequence([
                    .scale(
                        to: 1.6,
                        duration: 0.7
                    ),

                    .scale(
                        to: 0.85,
                        duration: 0.7
                    )
                ])
            )
        )
    }

    // MARK: - CONNECTION

    private func addConnection(
        parent: SCNNode,
        fromLatitude: CGFloat,
        fromLongitude: CGFloat,
        toLatitude: CGFloat,
        toLongitude: CGFloat
    ) {

        let start =
            globePosition(
                latitude: fromLatitude,
                longitude: fromLongitude,
                radius: 1.325
            )

        let end =
            globePosition(
                latitude: toLatitude,
                longitude: toLongitude,
                radius: 1.325
            )

        var points:
            [SCNVector3] = []

        let steps = 36

        for i in 0...steps {

            let t =
                CGFloat(i)
                / CGFloat(steps)

            let x =
                start.x
                + (end.x - start.x)
                * t

            let y =
                start.y
                + (end.y - start.y)
                * t

            let z =
                start.z
                + (end.z - start.z)
                * t

            let length =
                sqrt(
                    x * x
                    + y * y
                    + z * z
                )

            let arc =
                sin(
                    t * CGFloat.pi
                )
                * 0.30

            let scale =
                (1.325 + arc)
                / max(
                    length,
                    0.001
                )

            points.append(
                SCNVector3(
                    x * scale,
                    y * scale,
                    z * scale
                )
            )
        }

        let source =
            SCNGeometrySource(
                vertices: points
            )

        var indices:
            [Int32] = []

        for i in
            0..<(points.count - 1) {

            indices.append(
                Int32(i)
            )

            indices.append(
                Int32(i + 1)
            )
        }

        let element =
            SCNGeometryElement(
                indices: indices,
                primitiveType: .line
            )

        let geometry =
            SCNGeometry(
                sources: [source],
                elements: [element]
            )

        let material =
            SCNMaterial()

        material.diffuse.contents =
            NSColor(
                calibratedRed: 0,
                green: 1,
                blue: 0.16,
                alpha: 0.10
            )

        material.emission.contents =
            NSColor(
                calibratedRed: 0,
                green: 1,
                blue: 0.16,
                alpha: 0.24
            )

        material.lightingModel =
            .constant

        geometry.materials = [
            material
        ]

        parent.addChildNode(
            SCNNode(
                geometry: geometry
            )
        )
    }

    // MARK: - GLOBE POSITION

    private func globePosition(
        latitude: CGFloat,
        longitude: CGFloat,
        radius: CGFloat
    ) -> SCNVector3 {

        let lat =
            latitude
            * CGFloat.pi
            / 180

        let lon =
            longitude
            * CGFloat.pi
            / 180

        let x =
            radius
            * cos(lat)
            * sin(lon)

        let y =
            radius
            * sin(lat)

        let z =
            radius
            * cos(lat)
            * cos(lon)

        return SCNVector3(
            x,
            y,
            z
        )
    }

    // MARK: - SATELLITE

    private func createSatellite(
        parent: SCNNode,
        orbitRadius: CGFloat,
        duration: Double,
        tilt: CGFloat
    ) {

        let orbit =
            SCNNode()

        orbit.eulerAngles.x =
            tilt

        parent.addChildNode(
            orbit
        )

        let sphere =
            SCNSphere(
                radius: 0.021
            )

        let material =
            SCNMaterial()

        material.diffuse.contents =
            NSColor.white

        material.emission.contents =
            NSColor.green

        material.lightingModel =
            .constant

        sphere.materials = [
            material
        ]

        let satellite =
            SCNNode(
                geometry: sphere
            )

        satellite.position =
            SCNVector3(
                orbitRadius,
                0,
                0
            )

        orbit.addChildNode(
            satellite
        )

        orbit.runAction(
            .repeatForever(
                .rotateBy(
                    x: 0,
                    y: CGFloat.pi * 2,
                    z: 0,
                    duration: duration
                )
            )
        )
    }
}