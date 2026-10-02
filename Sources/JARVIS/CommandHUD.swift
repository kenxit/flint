import SwiftUI
import AppKit

enum JarvisModule: String, CaseIterable, Identifiable {

    case voice = "VOICE"
    case vision = "VISION"
    case chat = "CHAT"
    case study = "STUDY"
    case files = "FILES"
    case calendar = "CALENDAR"
    case reminders = "REMINDERS"
    case system = "SYSTEM"
    case battery = "BATTERY"
    case world = "WORLD"
    case inbox = "INBOX"
    case commands = "COMMANDS"

    var id: String {
        rawValue
    }

    var symbol: String {
        switch self {
        case .voice: return "waveform"
        case .vision: return "eye"
        case .chat: return "message"
        case .study: return "book.closed"
        case .files: return "folder"
        case .calendar: return "calendar"
        case .reminders: return "checklist"
        case .system: return "cpu"
        case .battery: return "battery.75percent"
        case .world: return "globe"
        case .inbox: return "tray"
        case .commands: return "command"
        }
    }

    var subtitle: String {
        switch self {
        case .voice: return "Speech Interface"
        case .vision: return "Screen Analysis"
        case .chat: return "AI Terminal"
        case .study: return "Knowledge Core"
        case .files: return "File Intelligence"
        case .calendar: return "Schedule"
        case .reminders: return "Tasks"
        case .system: return "Telemetry"
        case .battery: return "Power Core"
        case .world: return "Global Network"
        case .inbox: return "Smart Inbox"
        case .commands: return "Command Center"
        }
    }
}


enum HUDLayoutMode: String, CaseIterable, Identifiable {

    case tactical = "TACTICAL"
    case orbital = "ORBITAL"
    case command = "COMMAND"
    case minimal = "MINIMAL"
    case custom = "CUSTOM"

    var id: String {
        rawValue
    }

    var sliderValue: Double {
        switch self {
        case .tactical: return 0
        case .orbital: return 1
        case .command: return 2
        case .minimal: return 3
        case .custom: return 4
        }
    }

    static func fromSliderValue(
        _ value: Double
    ) -> HUDLayoutMode {

        switch Int(value.rounded()) {
        case 0: return .tactical
        case 1: return .orbital
        case 2: return .command
        case 3: return .minimal
        default: return .custom
        }
    }
}

struct CommandHUD: View {

    @Binding var isOpen: Bool

    @State private var selectedModule:
        JarvisModule? = nil

    @ObservedObject private var network =
        NetworkMonitor.shared

    @State private var pulse = false
    @State private var appear = false

    @State private var hudEditMode = false

    @AppStorage("jarvis.hud.lock")
    private var lockHUD = false

    @State private var hudLayoutMode:
        HUDLayoutMode =
            Self.loadHUDLayoutMode()
    @State private var modulePositions:
        [JarvisModule: CGPoint] =
            Self.loadModulePositions()

    @State private var moduleSizes:
        [JarvisModule: CGSize] =
            Self.loadModuleSizes()

    @State private var snapGuideX:
        CGFloat? = nil

    @State private var snapGuideY:
        CGFloat? = nil

    @State private var launchModule:
        JarvisModule? = nil

    @State private var launchProgress:
        CGFloat = 0

    private let leftModules:
        [JarvisModule] = [
            .voice,
            .vision,
            .chat,
            .study,
            .files,
            .calendar
        ]

    private let rightModules:
        [JarvisModule] = [
            .reminders,
            .system,
            .battery,
            .world,
            .inbox,
            .commands
        ]

    var body: some View {

        ZStack {

            RoundedRectangle(
                cornerRadius: 18
            )
            .fill(
                Color.black.opacity(0.965)
            )

            RoundedRectangle(
                cornerRadius: 18
            )
            .stroke(
                Color.green.opacity(0.22),
                lineWidth: 1
            )
            .shadow(
                color: Color.green.opacity(0.12),
                radius: 10
            )
            .allowsHitTesting(false)

            backgroundGrid

            if let selectedModule {

                expandedModulePanel(
                    module: selectedModule
                )
                .transition(
                    .scale(scale: 0.96)
                    .combined(with: .opacity)
                )

            } else {

                ZStack {

                    centerSection

                    floatingModuleCanvas
                }
                .transition(
                    .opacity
                )
            }

            topBar

            bottomBar
        }
        .frame(
            width: 900,
            height: 700
        )
        .onAppear {

            withAnimation(
                .easeOut(duration: 0.5)
            ) {
                appear = true
            }

            withAnimation(
                .easeInOut(duration: 1.2)
                .repeatForever(
                    autoreverses: true
                )
            ) {
                pulse = true
            }
        }
        .onDisappear {
            NotificationCenter.default.post(
                name: .jarvisHUDEditUnlock,
                object: nil
            )
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .jarvisSelectVisionModule
            )
        ) { _ in

            JarvisModuleWindowManager.shared.open(
                .vision
            )

            closeHUD()
        }
    }

    // MARK: - CENTER

    private var centerSection:
        some View {

        VStack(
            spacing: 18
        ) {

            Spacer()

            ZStack {

                Circle()
                    .stroke(
                        Color.green.opacity(0.08),
                        lineWidth: 1
                    )
                    .frame(
                        width: 290,
                        height: 290
                    )

                Circle()
                    .stroke(
                        Color.green.opacity(0.04),
                        lineWidth: 1
                    )
                    .frame(
                        width: 330,
                        height: 330
                    )

                Circle()
                    .stroke(
                        Color.green.opacity(
                            pulse
                            ? 0.15
                            : 0.06
                        ),
                        lineWidth: 1
                    )
                    .frame(
                        width:
                            pulse
                            ? 355
                            : 340,

                        height:
                            pulse
                            ? 355
                            : 340
                    )

                Button {

                    closeHUD()

                } label: {

                    FullHUD()
                        .frame(
                            width: 230,
                            height: 230
                        )
                        .contentShape(
                            Circle()
                        )
                }
                .buttonStyle(.plain)
                .help("Collapse JARVIS HUD")
            }

            VStack(
                spacing: 4
            ) {

                Text("JARVIS")
                    .font(
                        .system(
                            size: 18,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.98)
                    )
                    .shadow(
                        color: Color.green.opacity(0.62),
                        radius: 6
                    )

                Text(
                    "GLOBAL COMMAND INTERFACE"
                )
                .font(
                    .system(
                        size: 8,
                        weight: .semibold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.72)
                )
                .shadow(
                    color: Color.green.opacity(0.20),
                    radius: 3
                )

                Button {

                    shutdownJarvis()

                } label: {

                    HStack(
                        spacing: 6
                    ) {

                        Image(
                            systemName:
                                "power"
                        )

                        Text("SHUTDOWN")
                    }
                    .font(
                        .system(
                            size: 7,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.62)
                    )
                    .padding(
                        .horizontal,
                        11
                    )
                    .padding(
                        .vertical,
                        6
                    )
                    .background(
                        Color.green.opacity(0.035)
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 5
                        )
                        .stroke(
                            Color.green.opacity(0.13),
                            lineWidth: 1
                        )
                    )
                }
                .buttonStyle(.plain)
                .padding(
                    .top,
                    7
                )
                .help(
                    "Shutdown JARVIS"
                )
            }

            Spacer()
        }
        .frame(
            width: 340
        )
    }

    // MARK: - SHUTDOWN

    private func shutdownJarvis() {

        SpeechManager.shared.speak(
            "Goodnight. I'll be here when you need me."
        )

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.0
        ) {

            NotificationCenter.default.post(
                name:
                    .jarvisShutdownAnimation,
                object: nil
            )
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 4.0
        ) {

            NSApp.terminate(nil)
        }
    }


    // MARK: - CLOSE

    private var lockHUDButton: some View {

        HStack(spacing: 7) {

            Image(
                systemName:
                    lockHUD
                    ? "lock.fill"
                    : "lock.open"
            )
            .font(
                .system(
                    size: 8,
                    weight: .semibold
                )
            )
            .foregroundStyle(
                lockHUD
                ? Color.yellow.opacity(0.88)
                : Color.green.opacity(0.52)
            )

            Text(
                "LOCK HUD"
            )
            .font(
                .system(
                    size: 7,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                lockHUD
                ? Color.yellow.opacity(0.88)
                : Color.green.opacity(0.62)
            )

            Toggle(
                "",
                isOn:
                    $lockHUD
            )
            .labelsHidden()
            .toggleStyle(
                .switch
            )
            .controlSize(
                .mini
            )
        }
        .padding(
            .horizontal,
            8
        )
        .frame(
            height: 24
        )
        .background(
            lockHUD
            ? Color.yellow.opacity(0.045)
            : Color.green.opacity(0.025)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                lockHUD
                ? Color.yellow.opacity(0.20)
                : Color.green.opacity(0.10),
                lineWidth: 1
            )
        )
        .help(
            lockHUD
            ? "HUD stays open when modules launch"
            : "Modules may collapse the HUD"
        )
    }

    private func closeHUD() {

        /*
         Najpierw bezpośrednio zmieniamy
         stan OrbView przez Binding.
        */

        withAnimation(
            .spring(
                response: 0.42,
                dampingFraction: 0.84
            )
        ) {
            isOpen = false
        }

        /*
         Następnie HUDWindow dostaje informację,
         że fizyczne okno ma wrócić do 230x230.
        */

        NotificationCenter.default.post(
            name: .jarvisCollapseHUD,
            object: nil
        )
    }

    // MARK: - MODULE COLUMN

    private func moduleColumn(
        modules: [JarvisModule],
        alignment: HorizontalAlignment
    ) -> some View {

        VStack(
            alignment: alignment,
            spacing: 13
        ) {

            ForEach(
                Array(
                    modules.enumerated()
                ),
                id: \.element.id
            ) { index, module in

                ModuleButton(
                    module: module,
                    selected:
                        selectedModule
                        == module
                ) {

                    if module == .vision
                        || module == .chat
                        || module == .system {

                        JarvisModuleWindowManager.shared.open(
                            module
                        )

                        if !lockHUD {
                            closeHUD()
                        }

                    } else {

                        withAnimation(
                            .spring(
                                response: 0.38,
                                dampingFraction: 0.8
                            )
                        ) {

                            if selectedModule
                                == module {

                                selectedModule = nil

                            } else {

                                selectedModule =
                                    module
                            }
                        }
                    }
                }
                .offset(
                    x:
                        appear
                        ? 0
                        : (
                            alignment
                                == .trailing
                            ? -40
                            : 40
                        )
                )
                .opacity(
                    appear
                    ? 1
                    : 0
                )
                .animation(
                    .easeOut(
                        duration: 0.35
                    )
                    .delay(
                        Double(index)
                        * 0.04
                    ),
                    value: appear
                )
            }
        }
        .frame(
            width: 190
        )
    }


    // MARK: - FLOATING HUD MODULES

    private var floatingModuleCanvas:
        some View {

        ZStack {

            if hudEditMode {

                // Visible edit grid: major lines every 50 pt.
                ForEach(
                    Array(stride(from: 50, through: 850, by: 50)),
                    id: \.self
                ) { x in
                    Rectangle()
                        .fill(
                            Color.yellow.opacity(
                                x == 450
                                ? 0.30
                                : 0.12
                            )
                        )
                        .frame(
                            width:
                                x == 450
                                ? 1
                                : 0.5,
                            height: 558
                        )
                        .position(
                            x: CGFloat(x),
                            y: 351
                        )
                        .allowsHitTesting(false)
                }

                ForEach(
                    Array(stride(from: 100, through: 600, by: 50)),
                    id: \.self
                ) { y in
                    Rectangle()
                        .fill(
                            Color.yellow.opacity(
                                y == 350
                                ? 0.30
                                : 0.12
                            )
                        )
                        .frame(
                            width: 860,
                            height:
                                y == 350
                                ? 1
                                : 0.5
                        )
                        .position(
                            x: 450,
                            y: CGFloat(y)
                        )
                        .allowsHitTesting(false)
                }

                if let snapGuideX {
                    Rectangle()
                        .fill(
                            Color.yellow.opacity(0.72)
                        )
                        .frame(
                            width: 1,
                            height: 558
                        )
                        .position(
                            x: snapGuideX,
                            y: 351
                        )
                        .shadow(
                            color: Color.yellow.opacity(0.35),
                            radius: 2
                        )
                        .allowsHitTesting(false)
                }

                if let snapGuideY {
                    Rectangle()
                        .fill(
                            Color.yellow.opacity(0.72)
                        )
                        .frame(
                            width: 860,
                            height: 1
                        )
                        .position(
                            x: 450,
                            y: snapGuideY
                        )
                        .shadow(
                            color: Color.yellow.opacity(0.35),
                            radius: 2
                        )
                        .allowsHitTesting(false)
                }
            }

            if let launchModule {

                HUDModuleLaunchEffect(
                    mode: hudLayoutMode,
                    progress: launchProgress
                )
                .frame(
                    width: 120,
                    height: 120
                )
                .position(
                    displayPosition(
                        for: launchModule
                    )
                )
                .allowsHitTesting(false)
                .zIndex(50)
            }

            ForEach(
                visibleModules
            ) { module in

                FloatingHUDModule(
                    module: module,
                    position:
                        displayPosition(
                            for: module
                        ),
                    size:
                        displaySize(
                            for: module
                        ),
                    editMode:
                        hudEditMode
                        && hudLayoutMode == .custom,
                    layoutMode:
                        hudLayoutMode,
                    onMove: { point in
                        let size =
                            moduleSizes[module]
                            ?? Self.defaultModuleSize

                        let result =
                            snappedModulePosition(
                                point,
                                moving: module,
                                size: size
                            )

                        modulePositions[module] =
                            Self.clampedModulePosition(
                                result.point,
                                size: size
                            )

                        snapGuideX =
                            result.guideX
                        snapGuideY =
                            result.guideY
                    },
                    onMoveEnded: {
                        snapGuideX = nil
                        snapGuideY = nil
                        saveModulePositions()
                    },
                    onResize: { requestedSize in
                        let newSize =
                            Self.clampedModuleSize(
                                requestedSize
                            )
                        moduleSizes[module] =
                            newSize

                        let currentPosition =
                            modulePositions[module]
                            ?? Self.defaultPosition(
                                for: module
                            )
                        modulePositions[module] =
                            Self.clampedModulePosition(
                                currentPosition,
                                size: newSize
                            )
                    },
                    onResizeEnded: {
                        saveModuleSizes()
                        saveModulePositions()
                    },
                    onOpen: {

                        guard !(
                            hudEditMode
                            && hudLayoutMode == .custom
                        ) else {
                            return
                        }

                        launchModule =
                            module

                        launchProgress =
                            0

                        DispatchQueue.main.async {

                            withAnimation(
                                .timingCurve(
                                    0.10,
                                    0.82,
                                    0.18,
                                    1.0,
                                    duration: 0.62
                                )
                            ) {
                                launchProgress =
                                    1
                            }
                        }

                        // The cinematic wave plays first.
                        // Only after it reads on-screen do we fade into the module.
                        DispatchQueue.main.asyncAfter(
                            deadline: .now() + 0.58
                        ) {

                            if module == .vision
                                || module == .chat
                                || module == .system {

                                JarvisModuleWindowManager.shared.open(
                                    module
                                )

                                if !lockHUD {
                                    closeHUD()
                                }

                            } else {

                                withAnimation(
                                    .easeInOut(
                                        duration: 0.34
                                    )
                                ) {
                                    selectedModule =
                                        module
                                }
                            }
                        }

                        DispatchQueue.main.asyncAfter(
                            deadline: .now() + 0.96
                        ) {
                            launchModule =
                                nil
                            launchProgress =
                                0
                        }
                    }
                )
            }
        }
        .frame(
            width: 900,
            height: 700
        )
    }

    // MARK: - HUD LAYOUT MODES

    private var visibleModules:
        [JarvisModule] {

        switch hudLayoutMode {
        case .minimal:
            return [
                .voice,
                .vision,
                .system,
                .commands
            ]

        default:
            return JarvisModule.allCases
        }
    }

    private func displayPosition(
        for module: JarvisModule
    ) -> CGPoint {

        switch hudLayoutMode {

        case .tactical:
            return Self.defaultPosition(
                for: module
            )

        case .orbital:
            return Self.orbitalPosition(
                for: module
            )

        case .command:
            return Self.commandPosition(
                for: module
            )

        case .minimal:
            return Self.minimalPosition(
                for: module
            )

        case .custom:
            return modulePositions[module]
                ?? Self.defaultPosition(
                    for: module
                )
        }
    }

    private func displaySize(
        for module: JarvisModule
    ) -> CGSize {

        switch hudLayoutMode {

        case .tactical:
            return Self.defaultModuleSize

        case .orbital:
            return CGSize(
                width: 150,
                height: 44
            )

        case .command:
            return CGSize(
                width: 128,
                height: 44
            )

        case .minimal:
            return CGSize(
                width: 170,
                height: 46
            )

        case .custom:
            return moduleSizes[module]
                ?? Self.defaultModuleSize
        }
    }

    private func setHUDLayoutMode(
        _ newMode: HUDLayoutMode
    ) {

        if newMode != .custom,
           hudEditMode {

            hudEditMode = false

            NotificationCenter.default.post(
                name: .jarvisHUDEditUnlock,
                object: nil
            )
        }

        withAnimation(
            .spring(
                response: 0.42,
                dampingFraction: 0.86
            )
        ) {
            hudLayoutMode = newMode
            snapGuideX = nil
            snapGuideY = nil
        }

        UserDefaults.standard.set(
            newMode.rawValue,
            forKey:
                "jarvis.hud.layout.mode"
        )
    }

    private static func loadHUDLayoutMode()
        -> HUDLayoutMode {

        guard
            let raw =
                UserDefaults.standard.string(
                    forKey:
                        "jarvis.hud.layout.mode"
                ),
            let mode =
                HUDLayoutMode(
                    rawValue: raw
                )
        else {
            return .tactical
        }

        return mode
    }

    private static func orbitalPosition(
        for module: JarvisModule
    ) -> CGPoint {

        switch module {
        case .voice:
            return CGPoint(x: 450, y: 105)

        case .vision:
            return CGPoint(x: 610, y: 125)

        case .chat:
            return CGPoint(x: 735, y: 195)

        case .study:
            return CGPoint(x: 775, y: 310)

        case .files:
            return CGPoint(x: 735, y: 505)

        case .calendar:
            return CGPoint(x: 610, y: 575)

        case .reminders:
            return CGPoint(x: 450, y: 600)

        case .system:
            return CGPoint(x: 290, y: 575)

        case .battery:
            return CGPoint(x: 165, y: 505)

        case .world:
            return CGPoint(x: 125, y: 310)

        case .inbox:
            return CGPoint(x: 165, y: 195)

        case .commands:
            return CGPoint(x: 290, y: 125)
        }
    }

    private static func commandPosition(
        for module: JarvisModule
    ) -> CGPoint {

        let x: [CGFloat] = [
            95,
            237,
            379,
            521,
            663,
            805
        ]

        switch module {

        case .voice:
            return CGPoint(x: x[0], y: 120)

        case .vision:
            return CGPoint(x: x[1], y: 120)

        case .chat:
            return CGPoint(x: x[2], y: 120)

        case .study:
            return CGPoint(x: x[3], y: 120)

        case .files:
            return CGPoint(x: x[4], y: 120)

        case .calendar:
            return CGPoint(x: x[5], y: 120)

        case .reminders:
            return CGPoint(x: x[0], y: 580)

        case .system:
            return CGPoint(x: x[1], y: 580)

        case .battery:
            return CGPoint(x: x[2], y: 580)

        case .world:
            return CGPoint(x: x[3], y: 580)

        case .inbox:
            return CGPoint(x: x[4], y: 580)

        case .commands:
            return CGPoint(x: x[5], y: 580)
        }
    }

    private static func minimalPosition(
        for module: JarvisModule
    ) -> CGPoint {

        switch module {
        case .voice:
            return CGPoint(x: 150, y: 235)

        case .vision:
            return CGPoint(x: 150, y: 465)

        case .system:
            return CGPoint(x: 750, y: 235)

        case .commands:
            return CGPoint(x: 750, y: 465)

        default:
            return defaultPosition(
                for: module
            )
        }
    }

    private func snappedModulePosition(
        _ point: CGPoint,
        moving module: JarvisModule,
        size: CGSize
    ) -> (
        point: CGPoint,
        guideX: CGFloat?,
        guideY: CGFloat?
    ) {

        // Base grid: always snaps to 10 pt while dragging.
        let grid: CGFloat = 10
        let magneticThreshold: CGFloat = 16

        var snapped =
            CGPoint(
                x:
                    (point.x / grid)
                    .rounded()
                    * grid,
                y:
                    (point.y / grid)
                    .rounded()
                    * grid
            )

        var guideX: CGFloat? = nil
        var guideY: CGFloat? = nil

        // Main HUD alignment axes.
        var xTargets: [CGFloat] = [
            135,
            450,
            765
        ]

        var yTargets: [CGFloat] = [
            150,
            215,
            280,
            350,
            420,
            485,
            550
        ]

        // Other module center lines.
        for other in JarvisModule.allCases
        where other != module {

            guard let otherPoint =
                modulePositions[other]
            else {
                continue
            }

            xTargets.append(
                otherPoint.x
            )
            yTargets.append(
                otherPoint.y
            )
        }

        if let nearestX =
            xTargets.min(
                by: {
                    abs($0 - point.x)
                    < abs($1 - point.x)
                }
            ),
           abs(nearestX - point.x)
            <= magneticThreshold
        {
            snapped.x = nearestX
            guideX = nearestX
        }

        if let nearestY =
            yTargets.min(
                by: {
                    abs($0 - point.y)
                    < abs($1 - point.y)
                }
            ),
           abs(nearestY - point.y)
            <= magneticThreshold
        {
            snapped.y = nearestY
            guideY = nearestY
        }

        return (
            point: snapped,
            guideX: guideX,
            guideY: guideY
        )
    }

    private static func defaultPosition(
        for module: JarvisModule
    ) -> CGPoint {

        switch module {
        case .voice: return CGPoint(x: 135, y: 150)
        case .vision: return CGPoint(x: 135, y: 215)
        case .chat: return CGPoint(x: 135, y: 280)
        case .study: return CGPoint(x: 135, y: 420)
        case .files: return CGPoint(x: 135, y: 485)
        case .calendar: return CGPoint(x: 135, y: 550)
        case .reminders: return CGPoint(x: 765, y: 150)
        case .system: return CGPoint(x: 765, y: 215)
        case .battery: return CGPoint(x: 765, y: 280)
        case .world: return CGPoint(x: 765, y: 420)
        case .inbox: return CGPoint(x: 765, y: 485)
        case .commands: return CGPoint(x: 765, y: 550)
        }
    }

    private static let defaultModuleSize =
        CGSize(width: 185, height: 48)

    private static func clampedModuleSize(
        _ size: CGSize
    ) -> CGSize {

        CGSize(
            width: min(max(size.width, 150), 320),
            height: min(max(size.height, 44), 120)
        )
    }

    private static func clampedModulePosition(
        _ point: CGPoint,
        size: CGSize
    ) -> CGPoint {

        let halfWidth = size.width / 2
        let halfHeight = size.height / 2

        let minX = 20 + halfWidth
        let maxX = 880 - halfWidth
        let minY = 72 + halfHeight
        let maxY = 630 - halfHeight

        return CGPoint(
            x: min(max(point.x, minX), maxX),
            y: min(max(point.y, minY), maxY)
        )
    }

    private static func loadModuleSizes()
        -> [JarvisModule: CGSize] {

        let defaults = UserDefaults.standard
        var sizes: [JarvisModule: CGSize] = [:]

        for module in JarvisModule.allCases {
            let widthKey =
                "jarvis.hud.module.\(module.rawValue).width"
            let heightKey =
                "jarvis.hud.module.\(module.rawValue).height"

            if
                defaults.object(forKey: widthKey) != nil,
                defaults.object(forKey: heightKey) != nil
            {
                sizes[module] =
                    clampedModuleSize(
                        CGSize(
                            width: defaults.double(forKey: widthKey),
                            height: defaults.double(forKey: heightKey)
                        )
                    )
            } else {
                sizes[module] = defaultModuleSize
            }
        }

        return sizes
    }

    private func saveModuleSizes() {

        let defaults = UserDefaults.standard

        for module in JarvisModule.allCases {
            guard let size = moduleSizes[module] else {
                continue
            }

            defaults.set(
                size.width,
                forKey:
                    "jarvis.hud.module.\(module.rawValue).width"
            )
            defaults.set(
                size.height,
                forKey:
                    "jarvis.hud.module.\(module.rawValue).height"
            )
        }
    }

    private static func loadModulePositions()
        -> [JarvisModule: CGPoint] {

        let defaults = UserDefaults.standard
        var positions:
            [JarvisModule: CGPoint] = [:]

        for module in JarvisModule.allCases {

            let xKey =
                "jarvis.hud.module.\(module.rawValue).x"
            let yKey =
                "jarvis.hud.module.\(module.rawValue).y"

            if
                defaults.object(forKey: xKey) != nil,
                defaults.object(forKey: yKey) != nil
            {
                positions[module] =
                    CGPoint(
                        x: defaults.double(forKey: xKey),
                        y: defaults.double(forKey: yKey)
                    )
            } else {
                positions[module] =
                    defaultPosition(for: module)
            }
        }

        return positions
    }

    private func saveModulePositions() {

        let defaults = UserDefaults.standard

        for module in JarvisModule.allCases {

            guard let point =
                modulePositions[module]
            else {
                continue
            }

            defaults.set(
                point.x,
                forKey:
                    "jarvis.hud.module.\(module.rawValue).x"
            )

            defaults.set(
                point.y,
                forKey:
                    "jarvis.hud.module.\(module.rawValue).y"
            )
        }
    }

    private func resetModulePositions() {

        var reset:
            [JarvisModule: CGPoint] = [:]

        for module in JarvisModule.allCases {
            reset[module] =
                Self.defaultPosition(for: module)
        }

        var resetSizes:
            [JarvisModule: CGSize] = [:]

        for module in JarvisModule.allCases {
            resetSizes[module] =
                Self.defaultModuleSize
        }

        withAnimation(
            .spring(
                response: 0.42,
                dampingFraction: 0.82
            )
        ) {
            modulePositions = reset
            moduleSizes = resetSizes
            snapGuideX = nil
            snapGuideY = nil
        }

        saveModulePositions()
        saveModuleSizes()
    }


    // MARK: - TOP BAR

    private var topBar:
        some View {

        VStack {

            HStack {

                HStack(
                    spacing: 6
                ) {

                    Circle()
                        .fill(
                            Color.green
                        )
                        .frame(
                            width: 5,
                            height: 5
                        )
                        .shadow(
                            color: .green,
                            radius:
                                pulse
                                ? 6
                                : 2
                        )

                    Text(
                        "JARVIS CORE"
                    )
                    .hudTopText()
                }

                HStack(
                    spacing: 8
                ) {

                    Button {

                        let newEditMode =
                            !hudEditMode

                        if newEditMode,
                           hudLayoutMode != .custom {

                            setHUDLayoutMode(
                                .custom
                            )
                        }

                        withAnimation(
                            .spring(
                                response: 0.34,
                                dampingFraction: 0.84
                            )
                        ) {
                            hudEditMode =
                                newEditMode
                        }

                        NotificationCenter.default.post(
                            name:
                                newEditMode
                                ? .jarvisHUDEditLock
                                : .jarvisHUDEditUnlock,
                            object: nil
                        )

                    } label: {

                        HudEditButtonLabel(
                            isEditing: hudEditMode
                        )
                    }
                    .buttonStyle(.plain)

                    if hudEditMode {

                        Button {
                            resetModulePositions()
                        } label: {

                            HStack(spacing: 5) {
                                Image(
                                    systemName:
                                        "arrow.counterclockwise"
                                )
                                Text("RESET")
                            }
                            .font(
                                .system(
                                    size: 7,
                                    weight: .bold,
                                    design: .monospaced
                                )
                            )
                            .foregroundStyle(
                                Color.green.opacity(0.55)
                            )
                            .padding(.horizontal, 8)
                            .frame(height: 24)
                            .background(
                                Color.green.opacity(0.025)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(
                                        Color.green.opacity(0.10),
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, 18)

                HUDLayoutSlider(
                    mode: hudLayoutMode,
                    onChange: { newMode in
                        setHUDLayoutMode(
                            newMode
                        )
                    }
                )
                .padding(.leading, 14)

                Spacer()

                HStack(
                    spacing: 14
                ) {

                    lockHUDButton

                    Button {

                        closeHUD()

                    } label: {

                        HStack(spacing: 5) {

                            Image(
                                systemName:
                                    "arrow.down.right.and.arrow.up.left"
                            )

                            Text("COLLAPSE")
                        }
                        .font(
                            .system(
                                size: 7,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.72)
                        )
                        .padding(.horizontal, 8)
                        .frame(height: 24)
                        .background(
                            Color.green.opacity(0.035)
                        )
                        .overlay(
                            RoundedRectangle(
                                cornerRadius: 5
                            )
                            .stroke(
                                Color.green.opacity(0.14),
                                lineWidth: 1
                            )
                        )
                    }
                    .buttonStyle(.plain)
                    .help(
                        "Collapse Extended HUD"
                    )

                    Text(
                        "SECURE LINK"
                    )
                    .hudTopText()

                    Text(
                        "HUD ACTIVE"
                    )
                    .hudTopText()

                    Text(
                        network.isOnline
                        ? "ONLINE"
                        : "OFFLINE"
                    )
                    .font(
                        .system(
                            size: 8,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        network.isOnline
                        ? Color.green.opacity(
                            pulse ? 1 : 0.55
                        )
                        : Color.red.opacity(0.92)
                    )
                }
            }

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.green
                                .opacity(0.25),
                            .clear
                        ],
                        startPoint:
                            .leading,
                        endPoint:
                            .trailing
                    )
                )
                .frame(
                    height: 1
                )
        }
        .padding(
            .horizontal,
            32
        )
        .padding(
            .top,
            20
        )
        .frame(
            maxHeight:
                .infinity,
            alignment:
                .top
        )
    }

    // MARK: - BOTTOM BAR

    private var bottomBar:
        some View {

        VStack {

            Spacer()

            VStack(
                spacing: 8
            ) {

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                .clear,
                                Color.green
                                    .opacity(
                                        0.18
                                    ),
                                .clear
                            ],
                            startPoint:
                                .leading,
                            endPoint:
                                .trailing
                        )
                    )
                    .frame(
                        height: 1
                    )

                HStack {

                    Text(
                        "CMD + J"
                    )
                    .hudBottomText()

                    Text(
                        "TEXT INTERFACE"
                    )
                    .hudBottomText()

                    Spacer()

                    HStack(
                        spacing: 5
                    ) {

                        Image(
                            systemName:
                                "command"
                        )

                        Text(
                            "COMMAND PALETTE"
                        )
                    }
                    .hudBottomText()

                    Spacer()

                    Text(
                        "F5 VOICE"
                    )
                    .hudBottomText()

                    Text(
                        "F7 VISION"
                    )
                    .hudBottomText()
                }
            }
            .padding(
                .horizontal,
                32
            )
            .padding(
                .bottom,
                18
            )
        }
    }

    // MARK: - MODULE DETAIL

    @ViewBuilder
    private func expandedModulePanel(
        module: JarvisModule
    ) -> some View {

        VStack(spacing: 0) {

            Spacer()
                .frame(height: 72)

            HStack {

                Button {

                    withAnimation(
                        .spring(
                            response: 0.38,
                            dampingFraction: 0.82
                        )
                    ) {
                        selectedModule = nil
                    }

                } label: {

                    HStack(spacing: 7) {

                        Image(
                            systemName:
                                "chevron.left"
                        )

                        Text("MODULES")
                    }
                    .font(
                        .system(
                            size: 9,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.72)
                    )
                    .padding(
                        .horizontal,
                        12
                    )
                    .padding(
                        .vertical,
                        8
                    )
                    .background(
                        Color.green.opacity(0.05)
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 6
                        )
                        .stroke(
                            Color.green.opacity(0.18),
                            lineWidth: 1
                        )
                    )
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 10) {

                    Image(
                        systemName:
                            module.symbol
                    )
                    .font(
                        .system(
                            size: 17,
                            weight: .light
                        )
                    )

                    VStack(
                        alignment: .leading,
                        spacing: 2
                    ) {

                        Text(
                            module.rawValue
                        )
                        .font(
                            .system(
                                size: 14,
                                weight: .bold,
                                design: .monospaced
                            )
                        )

                        Text(
                            module.subtitle
                        )
                        .font(
                            .system(
                                size: 7,
                                design: .monospaced
                            )
                        )
                        .opacity(0.45)
                    }
                }
                .foregroundStyle(
                    Color.green.opacity(0.9)
                )

                Spacer()

                Text("MODULE ACTIVE")
                    .font(
                        .system(
                            size: 8,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.55)
                    )
            }
            .padding(
                .horizontal,
                56
            )

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.green.opacity(0.24),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
                .padding(
                    .horizontal,
                    56
                )
                .padding(
                    .top,
                    18
                )

            Group {

                switch module {

                case .voice:
                    VoiceModuleControlPanel()

                case .vision:
                    VisionModuleControlPanel()

                default:
                    ModuleComingSoonPanel(
                        module: module
                    )
                }
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
        .padding(
            .bottom,
            54
        )
    }

    // MARK: - GRID

    private var backgroundGrid:
        some View {

        Canvas {
            context,
            size in

            let spacing:
                CGFloat = 35

            var path =
                Path()

            var x:
                CGFloat = 0

            while x
                <= size.width {

                path.move(
                    to: CGPoint(
                        x: x,
                        y: 0
                    )
                )

                path.addLine(
                    to: CGPoint(
                        x: x,
                        y: size.height
                    )
                )

                x += spacing
            }

            var y:
                CGFloat = 0

            while y
                <= size.height {

                path.move(
                    to: CGPoint(
                        x: 0,
                        y: y
                    )
                )

                path.addLine(
                    to: CGPoint(
                        x: size.width,
                        y: y
                    )
                )

                y += spacing
            }

            context.stroke(
                path,
                with:
                    .color(
                        Color.green
                            .opacity(
                                0.075
                            )
                    ),
                lineWidth:
                    0.5
            )
        }
        .mask {

            RadialGradient(
                colors: [
                    .white,
                    .white
                        .opacity(
                            0.45
                        ),
                    .clear
                ],
                center:
                    .center,
                startRadius:
                    50,
                endRadius:
                    440
            )
        }
    }

    
// MARK: - VOICE CONTROL PANEL

private enum VoicePanelPage {
    case overview
    case modes
    case editMode
}

struct VoiceModuleControlPanel: View {
    @ObservedObject private var settings = JarvisSettings.shared
    @State private var page: VoicePanelPage = .overview
    @State private var editingMode: JarvisVoiceMode = .normal
    @State private var testStatus = "READY"

    var body: some View {
        Group {
            switch page {
            case .overview: overviewPage
            case .modes: modesPage
            case .editMode: editModePage
            }
        }
        .padding(.top, 28)
    }

    private var overviewPage: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                VoiceControlRow(
                    icon: "speaker.wave.2",
                    title: "VOICE OUTPUT",
                    subtitle: settings.voiceOutputEnabled ? "Kokoro speech synthesis active" : "Text response only",
                    isOn: $settings.voiceOutputEnabled
                )

                VoiceControlRow(
                    icon: "mic",
                    title: "MIC INPUT",
                    subtitle: settings.microphoneEnabled ? "Push-to-talk microphone active" : "Microphone locked",
                    isOn: $settings.microphoneEnabled
                )

                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        page = .modes
                    }
                } label: {
                    VoiceModesTile(activeMode: settings.voiceMode)
                }
                .buttonStyle(.plain)
            }
            .frame(width: 330)

            VStack(alignment: .leading, spacing: 12) {
                currentProfileCard
                synthesisCard
                pushToTalkCard
                testVoiceButton
                Spacer()
            }
            .frame(width: 330)
        }
    }

    private var modesPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        page = .overview
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "chevron.left")
                        Text("VOICE")
                    }
                    .modifier(VoiceSmallButtonModifier())
                }
                .buttonStyle(.plain)

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("VOICE MODES")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.9))
                    Text("SELECT OR CUSTOMIZE A PROFILE")
                        .font(.system(size: 6.5, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.3))
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                ForEach(JarvisVoiceMode.allCases) { mode in
                    VoiceProfileTile(
                        mode: mode,
                        profile: settings.profile(for: mode),
                        isActive: settings.voiceMode == mode,
                        activate: {
                            settings.setMode(mode)
                            if !settings.voiceOutputEnabled { SpeechManager.shared.stop() }
                        },
                        edit: {
                            editingMode = mode
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                page = .editMode
                            }
                        }
                    )
                }
            }

            Spacer()
        }
        .frame(width: 684)
    }

    private var editModePage: some View {
        let profile = settings.profile(for: editingMode)

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        page = .modes
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "chevron.left")
                        Text("MODES")
                    }
                    .modifier(VoiceSmallButtonModifier())
                }
                .buttonStyle(.plain)

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(editingMode.rawValue)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.9))
                    Text("PROFILE CONFIGURATION")
                        .font(.system(size: 6.5, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.3))
                }
            }

            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    VoiceProfileSettingRow(
                        icon: "speaker.wave.2",
                        title: "VOICE OUTPUT",
                        subtitle: "Allow spoken Kokoro replies",
                        isOn: profile.voiceOutputEnabled,
                        action: {
                            settings.setVoiceOutput(!profile.voiceOutputEnabled, for: editingMode)
                        }
                    )

                    VoiceProfileSettingRow(
                        icon: "mic",
                        title: "MIC INPUT",
                        subtitle: "Allow push-to-talk input",
                        isOn: profile.microphoneEnabled,
                        action: {
                            settings.setMicrophone(!profile.microphoneEnabled, for: editingMode)
                        }
                    )
                }
                .frame(width: 330)

                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("PROFILE SUMMARY")
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.green.opacity(0.48))

                        VoiceProfileStatusLine(title: "VOICE OUTPUT", enabled: profile.voiceOutputEnabled)
                        VoiceProfileStatusLine(title: "MIC INPUT", enabled: profile.microphoneEnabled)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.52))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(Color.green.opacity(0.10), lineWidth: 1)
                    )

                    Button {
                        settings.setMode(editingMode)
                        if !settings.voiceOutputEnabled { SpeechManager.shared.stop() }
                    } label: {
                        HStack {
                            Image(systemName: settings.voiceMode == editingMode ? "checkmark.circle.fill" : "play.circle")
                            Text(settings.voiceMode == editingMode ? "PROFILE ACTIVE" : "ACTIVATE PROFILE")
                            Spacer()
                        }
                        .modifier(VoicePrimaryActionButtonModifier())
                    }
                    .buttonStyle(.plain)

                    Button {
                        settings.resetProfile(editingMode)
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("RESET DEFAULTS")
                            Spacer()
                        }
                        .modifier(VoiceSecondaryActionButtonModifier())
                    }
                    .buttonStyle(.plain)
                }
                .frame(width: 330)
            }

            Spacer()
        }
        .frame(width: 684)
    }

    private var currentProfileCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("CURRENT PROFILE")
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.48))
                Text(settings.voiceMode.rawValue)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(profileColor)
            }
            Spacer()
            Circle()
                .fill(profileColor)
                .frame(width: 6, height: 6)
                .shadow(color: profileColor, radius: 5)
        }
        .padding(14)
        .background(Color.black.opacity(0.52))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(profileColor.opacity(0.20), lineWidth: 1)
        )
    }

    private var synthesisCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SYNTHESIS ENGINE")
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.48))

            HStack {
                Text("KOKORO MLX")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.85))
                Spacer()
                Circle().fill(Color.green).frame(width: 5, height: 5).shadow(color: .green, radius: 5)
                Text("ONLINE")
                    .font(.system(size: 7, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.65))
            }

            Text("Voice: bm_fable  •  Speed: 1.18")
                .font(.system(size: 7, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.32))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.52))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.green.opacity(0.10), lineWidth: 1)
        )
    }

    private var pushToTalkCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("PUSH TO TALK")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.82))
                Text(settings.microphoneEnabled ? "Hold fn + F5" : "Microphone disabled")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.34))
            }
            Spacer()
            Text(settings.microphoneEnabled ? "F5" : "OFF")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(settings.microphoneEnabled ? Color.green.opacity(0.8) : Color.white.opacity(0.30))
        }
        .padding(14)
        .background(Color.black.opacity(0.52))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.green.opacity(0.10), lineWidth: 1)
        )
    }

    private var testVoiceButton: some View {
        Button {
            guard settings.voiceOutputEnabled else {
                testStatus = "OUTPUT OFF"
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { testStatus = "READY" }
                return
            }

            testStatus = "SPEAKING"
            SpeechManager.shared.speak("Voice systems operational.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { testStatus = "READY" }
        } label: {
            VoiceTestButtonLabel(
                status: testStatus,
                enabled:
                    settings.voiceOutputEnabled
            )
        }
        .buttonStyle(.plain)
    }

    private var profileColor: Color {
        switch settings.voiceMode {
        case .normal, .voiceOnly: return .green
        case .silent: return .yellow
        case .textOnly: return .cyan
        case .doNotDisturb: return .gray
        }
    }
}

private struct VoiceModesTile: View {
    let activeMode: JarvisVoiceMode
    @State private var hover = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color.green.opacity(hover ? 0.11 : 0.06))
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .light))
                    .foregroundStyle(Color.green.opacity(0.85))
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text("VOICE MODES")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.88))
                Text("ACTIVE: \(activeMode.rawValue)")
                    .font(.system(size: 6.5, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.34))
                Text("5 CUSTOM PROFILES")
                    .font(.system(size: 6, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.24))
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.green.opacity(0.42))
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(Color.black.opacity(0.52))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.green.opacity(hover ? 0.30 : 0.14), lineWidth: 1)
        )
        .onHover { value in
            withAnimation(.easeOut(duration: 0.15)) { hover = value }
        }
    }
}

private struct VoiceProfileTile: View {
    let mode: JarvisVoiceMode
    let profile: JarvisVoiceProfile
    let isActive: Bool
    let activate: () -> Void
    let edit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle()
                    .fill(isActive ? Color.green : Color.gray.opacity(0.4))
                    .frame(width: 6, height: 6)
                    .shadow(color: isActive ? Color.green : Color.clear, radius: 5)
                Text(mode.rawValue)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(isActive ? 0.95 : 0.65))
                Spacer()
                if isActive {
                    Text("ACTIVE")
                        .font(.system(size: 6, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.7))
                }
            }

            Text(mode.shortDescription)
                .font(.system(size: 6.5, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.3))

            HStack(spacing: 12) {
                VoiceMiniStatus(title: "VOICE", enabled: profile.voiceOutputEnabled)
                VoiceMiniStatus(title: "MIC", enabled: profile.microphoneEnabled)
            }

            HStack(spacing: 8) {
                Button(action: activate) {
                    Text(isActive ? "ACTIVE" : "USE")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? Color.green.opacity(0.5) : Color.green.opacity(0.9))
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .background(Color.green.opacity(0.06))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.green.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button(action: edit) {
                    HStack(spacing: 5) {
                        Image(systemName: "slider.horizontal.3")
                        Text("EDIT")
                    }
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.8))
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .background(Color.green.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.green.opacity(0.13), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 145, alignment: .topLeading)
        .background(Color.black.opacity(0.52))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.green.opacity(isActive ? 0.28 : 0.10), lineWidth: 1)
        )
    }
}

private struct VoiceProfileSettingRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(Color.green.opacity(0.78))
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.82))
                Text(subtitle)
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.32))
            }

            Spacer()

            Button(action: action) {
                VoiceStateButtonLabel(isOn: isOn)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color.black.opacity(0.52))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.green.opacity(0.10), lineWidth: 1))
    }
}

private struct VoiceMiniStatus: View {
    let title: String
    let enabled: Bool

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(enabled ? Color.green : Color.gray.opacity(0.5)).frame(width: 4, height: 4)
            Text("\(title) \(enabled ? "ON" : "OFF")")
                .font(.system(size: 6, weight: .semibold, design: .monospaced))
                .foregroundStyle(enabled ? Color.green.opacity(0.65) : Color.white.opacity(0.25))
        }
    }
}

private struct VoiceProfileStatusLine: View {
    let title: String
    let enabled: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 7, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.45))
            Spacer()
            Text(enabled ? "ON" : "OFF")
                .font(.system(size: 7, weight: .bold, design: .monospaced))
                .foregroundStyle(enabled ? Color.green.opacity(0.85) : Color.white.opacity(0.28))
        }
    }
}

struct VoiceControlRow: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(Color.green.opacity(0.78))
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.82))
                Text(subtitle)
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.32))
            }

            Spacer()

            Button {
                isOn.toggle()
                if !isOn { SpeechManager.shared.stop() }
            } label: {
                VoiceStateButtonLabel(isOn: isOn)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color.black.opacity(0.52))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.green.opacity(0.10), lineWidth: 1))
    }
}

private struct VoiceStateButtonLabel:
    View {

    let isOn: Bool

    var body: some View {

        HStack(spacing: 7) {

            Circle()
                .fill(dotColor)
                .frame(
                    width: 6,
                    height: 6
                )
                .shadow(
                    color: shadowColor,
                    radius: 5
                )

            Text(
                isOn ? "ON" : "OFF"
            )
            .font(
                .system(
                    size: 8,
                    weight: .bold,
                    design: .monospaced
                )
            )
        }
        .foregroundStyle(textColor)
        .frame(
            width: 68,
            height: 30
        )
        .background(backgroundColor)
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                borderColor,
                lineWidth: 1
            )
        )
    }

    private var dotColor: Color {
        isOn
            ? Color.green
            : Color.gray.opacity(0.7)
    }

    private var shadowColor: Color {
        isOn
            ? Color.green
            : Color.clear
    }

    private var textColor: Color {
        isOn
            ? Color.green.opacity(0.9)
            : Color.white.opacity(0.35)
    }

    private var backgroundColor: Color {
        isOn
            ? Color.green.opacity(0.08)
            : Color.white.opacity(0.025)
    }

    private var borderColor: Color {
        isOn
            ? Color.green.opacity(0.28)
            : Color.white.opacity(0.08)
    }
}


private struct VoiceTestButtonLabel:
    View {

    let status: String
    let enabled: Bool

    var body: some View {

        HStack {

            Image(
                systemName:
                    "waveform.badge.mic"
            )

            Text("TEST VOICE")

            Spacer()

            Text(status)
                .opacity(0.55)
        }
        .font(
            .system(
                size: 9,
                weight: .semibold,
                design: .monospaced
            )
        )
        .foregroundStyle(textColor)
        .padding(
            .horizontal,
            14
        )
        .frame(height: 42)
        .background(backgroundColor)
        .overlay(
            RoundedRectangle(
                cornerRadius: 7
            )
            .stroke(
                borderColor,
                lineWidth: 1
            )
        )
    }

    private var textColor: Color {
        enabled
            ? Color.green.opacity(0.82)
            : Color.white.opacity(0.28)
    }

    private var backgroundColor: Color {
        enabled
            ? Color.green.opacity(0.05)
            : Color.white.opacity(0.015)
    }

    private var borderColor: Color {
        enabled
            ? Color.green.opacity(0.18)
            : Color.white.opacity(0.06)
    }
}


private struct VoiceSmallButtonModifier:
    ViewModifier {

    func body(
        content: Content
    ) -> some View {

        content
            .font(
                .system(
                    size: 8,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.72)
            )
            .padding(
                .horizontal,
                11
            )
            .padding(
                .vertical,
                7
            )
            .background(
                Color.green.opacity(0.05)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 6
                )
                .stroke(
                    Color.green.opacity(0.16),
                    lineWidth: 1
                )
            )
    }
}


private struct VoicePrimaryActionButtonModifier:
    ViewModifier {

    func body(
        content: Content
    ) -> some View {

        content
            .font(
                .system(
                    size: 8,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.88)
            )
            .padding(
                .horizontal,
                13
            )
            .frame(height: 40)
            .background(
                Color.green.opacity(0.07)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 6
                )
                .stroke(
                    Color.green.opacity(0.20),
                    lineWidth: 1
                )
            )
    }
}


private struct VoiceSecondaryActionButtonModifier:
    ViewModifier {

    func body(
        content: Content
    ) -> some View {

        content
            .font(
                .system(
                    size: 8,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.58)
            )
            .padding(
                .horizontal,
                13
            )
            .frame(height: 40)
            .background(
                Color.green.opacity(0.025)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 6
                )
                .stroke(
                    Color.green.opacity(0.10),
                    lineWidth: 1
                )
            )
    }
}

// MARK: - MODULE PLACEHOLDER

struct ModuleComingSoonPanel:
    View {

    let module: JarvisModule

    var body: some View {

        VStack(spacing: 12) {

            Image(
                systemName:
                    module.symbol
            )
            .font(
                .system(
                    size: 36,
                    weight: .ultraLight
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.45)
            )

            Text(
                "\(module.rawValue) MODULE"
            )
            .font(
                .system(
                    size: 13,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.72)
            )

            Text(
                "CONTROL INTERFACE COMING ONLINE SOON"
            )
            .font(
                .system(
                    size: 7,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.28)
            )
        }
    }
}


// MARK: - CONNECTION LINES

    private var connectionLines:
        some View {

        ZStack {

            HUDConnectionLine(
                start:
                    CGPoint(
                        x: 210,
                        y: 145
                    ),
                end:
                    CGPoint(
                        x: 360,
                        y: 250
                    )
            )

            HUDConnectionLine(
                start:
                    CGPoint(
                        x: 210,
                        y: 555
                    ),
                end:
                    CGPoint(
                        x: 360,
                        y: 450
                    )
            )

            HUDConnectionLine(
                start:
                    CGPoint(
                        x: 690,
                        y: 145
                    ),
                end:
                    CGPoint(
                        x: 540,
                        y: 250
                    )
            )

            HUDConnectionLine(
                start:
                    CGPoint(
                        x: 690,
                        y: 555
                    ),
                end:
                    CGPoint(
                        x: 540,
                        y: 450
                    )
            )
        }
    }
}

// MARK: - HUD LAYOUT SLIDER

private struct HUDLayoutSlider:
    View {

    let mode: HUDLayoutMode
    let onChange:
        (HUDLayoutMode) -> Void

    private var sliderBinding:
        Binding<Double> {

        Binding(
            get: {
                mode.sliderValue
            },
            set: { value in
                onChange(
                    HUDLayoutMode
                        .fromSliderValue(
                            value
                        )
                )
            }
        )
    }

    var body: some View {

        VStack(
            spacing: 2
        ) {

            HStack(
                spacing: 5
            ) {

                Text("LAYOUT")
                    .font(
                        .system(
                            size: 6,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.42)
                    )

                Text(mode.rawValue)
                    .font(
                        .system(
                            size: 7,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        mode == .custom
                        ? Color.yellow.opacity(0.92)
                        : Color.green.opacity(0.90)
                    )
                    .frame(
                        width: 54,
                        alignment: .leading
                    )
            }

            Slider(
                value: sliderBinding,
                in: 0...4,
                step: 1
            )
            .tint(
                mode == .custom
                ? .yellow
                : .green
            )
            .frame(
                width: 145
            )
            .controlSize(.mini)
        }
        .frame(
            width: 155,
            height: 28
        )
    }
}

// MARK: - HUD EDIT BUTTON LABEL

private struct HudEditButtonLabel:
    View {

    let isEditing: Bool

    private var iconName: String {
        isEditing
        ? "checkmark"
        : "move.3d"
    }

    private var title: String {
        isEditing
        ? "DONE"
        : "EDIT HUD"
    }

    private var foregroundColor: Color {
        isEditing
        ? Color.yellow.opacity(0.95)
        : Color.green.opacity(0.62)
    }

    private var backgroundColor: Color {
        isEditing
        ? Color.yellow.opacity(0.06)
        : Color.green.opacity(0.035)
    }

    private var borderColor: Color {
        isEditing
        ? Color.yellow.opacity(0.30)
        : Color.green.opacity(0.13)
    }

    var body: some View {

        HStack(spacing: 5) {

            Image(
                systemName: iconName
            )

            Text(title)
        }
        .font(
            .system(
                size: 7,
                weight: .bold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            foregroundColor
        )
        .padding(
            .horizontal,
            9
        )
        .frame(height: 24)
        .background(
            backgroundColor
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                borderColor,
                lineWidth: 1
            )
        )
    }
}


// MARK: - FLOATING HUD MODULE

private struct FloatingHUDModule:
    View {

    let module: JarvisModule
    let position: CGPoint
    let size: CGSize
    let editMode: Bool
    let layoutMode: HUDLayoutMode
    let onMove: (CGPoint) -> Void
    let onMoveEnded: () -> Void
    let onResize: (CGSize) -> Void
    let onResizeEnded: () -> Void
    let onOpen: () -> Void

    @State private var dragStart:
        CGPoint? = nil

    @State private var resizeStart:
        CGSize? = nil

    // Local visual drag offset.
    // The tile follows the mouse immediately instead of waiting
    // for the parent dictionary/state to redraw.
    @GestureState private var liveDragTranslation:
        CGSize = .zero

    @State private var commandImpact =
        false

    @State private var orbitalPulse =
        false

    @State private var tacticalFlash =
        false

    @State private var minimalFlash =
        false

    var body: some View {

        ZStack(alignment: .bottomTrailing) {

            ModuleButton(
                module: module,
                selected: false,
                customSize: size
            ) {
                triggerOpenEffect()
            }

            // COMMAND: fast multi-ring "impact" wave from the selected tile.
            if layoutMode == .command,
               commandImpact {

                ForEach(
                    0..<3,
                    id: \.self
                ) { index in

                    Circle()
                        .stroke(
                            Color.green.opacity(
                                0.85
                                - Double(index) * 0.20
                            ),
                            lineWidth:
                                index == 0
                                ? 2.0
                                : 1.0
                        )
                        .frame(
                            width: max(
                                size.width,
                                size.height
                            ),
                            height: max(
                                size.width,
                                size.height
                            )
                        )
                        .scaleEffect(
                            commandImpact
                            ? 5.2
                              + CGFloat(index) * 0.85
                            : 0.18
                        )
                        .opacity(
                            commandImpact
                            ? 0.0
                            : 0.95
                        )
                        .shadow(
                            color:
                                Color.green.opacity(0.60),
                            radius:
                                index == 0
                                ? 8
                                : 4
                        )
                        .animation(
                            .timingCurve(
                                0.12,
                                0.82,
                                0.24,
                                1.0,
                                duration:
                                    0.42
                                    + Double(index) * 0.07
                            ),
                            value: commandImpact
                        )
                        .allowsHitTesting(false)
                }

                RoundedRectangle(
                    cornerRadius: 7
                )
                .fill(
                    Color.green.opacity(0.18)
                )
                .frame(
                    width: size.width,
                    height: size.height
                )
                .shadow(
                    color: Color.green.opacity(0.75),
                    radius: 14
                )
                .allowsHitTesting(false)
            }

            // ORBITAL: a larger pulse that visually travels outward toward
            // the ring of modules around the globe.
            if layoutMode == .orbital,
               orbitalPulse {

                Circle()
                    .trim(
                        from: 0.04,
                        to: 0.92
                    )
                    .stroke(
                        Color.green.opacity(0.82),
                        style:
                            StrokeStyle(
                                lineWidth: 1.6,
                                lineCap: .round,
                                dash: [7, 5]
                            )
                    )
                    .frame(
                        width: 76,
                        height: 76
                    )
                    .scaleEffect(
                        orbitalPulse
                        ? 6.4
                        : 0.24
                    )
                    .rotationEffect(
                        .degrees(
                            orbitalPulse
                            ? 210
                            : -25
                        )
                    )
                    .opacity(
                        orbitalPulse
                        ? 0.0
                        : 1.0
                    )
                    .shadow(
                        color: Color.green.opacity(0.72),
                        radius: 8
                    )
                    .animation(
                        .timingCurve(
                            0.10,
                            0.75,
                            0.18,
                            1.0,
                            duration: 0.52
                        ),
                        value: orbitalPulse
                    )
                    .allowsHitTesting(false)

                Circle()
                    .stroke(
                        Color.green.opacity(0.38),
                        lineWidth: 0.8
                    )
                    .frame(
                        width: 58,
                        height: 58
                    )
                    .scaleEffect(
                        orbitalPulse
                        ? 5.4
                        : 0.30
                    )
                    .opacity(
                        orbitalPulse
                        ? 0.0
                        : 0.8
                    )
                    .animation(
                        .easeOut(
                            duration: 0.44
                        ),
                        value: orbitalPulse
                    )
                    .allowsHitTesting(false)
            }

            if layoutMode == .tactical,
               tacticalFlash {

                RoundedRectangle(
                    cornerRadius: 7
                )
                .stroke(
                    Color.green.opacity(0.95),
                    lineWidth: 1.4
                )
                .frame(
                    width: size.width + 8,
                    height: size.height + 8
                )
                .shadow(
                    color: Color.green.opacity(0.75),
                    radius: 10
                )
                .allowsHitTesting(false)
            }

            if layoutMode == .minimal,
               minimalFlash {

                RoundedRectangle(
                    cornerRadius: 7
                )
                .fill(
                    Color.green.opacity(0.12)
                )
                .frame(
                    width: size.width,
                    height: size.height
                )
                .allowsHitTesting(false)
            }

            if editMode {

                RoundedRectangle(
                    cornerRadius: 7
                )
                .stroke(
                    Color.yellow.opacity(0.55),
                    style:
                        StrokeStyle(
                            lineWidth: 1,
                            dash: [4, 3]
                        )
                )
                .allowsHitTesting(false)

                Image(
                    systemName:
                        "arrow.up.and.down.and.arrow.left.and.right"
                )
                .font(
                    .system(
                        size: 7,
                        weight: .bold
                    )
                )
                .foregroundStyle(
                    Color.yellow.opacity(0.85)
                )
                .padding(5)
                .background(
                    Circle()
                        .fill(
                            Color.black.opacity(0.88)
                        )
                )
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .topTrailing
                )
                .offset(x: 4, y: -4)
                .allowsHitTesting(false)

                ZStack {

                    RoundedRectangle(
                        cornerRadius: 4
                    )
                    .fill(
                        Color.black.opacity(0.94)
                    )

                    RoundedRectangle(
                        cornerRadius: 4
                    )
                    .stroke(
                        Color.yellow.opacity(0.9),
                        lineWidth: 1
                    )

                    Image(
                        systemName:
                            "arrow.up.left.and.arrow.down.right"
                    )
                    .font(
                        .system(
                            size: 8,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(
                        Color.yellow.opacity(0.95)
                    )
                }
                .frame(width: 22, height: 22)
                .offset(x: 7, y: 7)
                .contentShape(Rectangle())
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in

                            if resizeStart == nil {
                                resizeStart = size
                            }

                            guard let start =
                                resizeStart
                            else {
                                return
                            }

                            onResize(
                                CGSize(
                                    width:
                                        start.width
                                        + value.translation.width,
                                    height:
                                        start.height
                                        + value.translation.height
                                )
                            )
                        }
                        .onEnded { _ in
                            resizeStart = nil
                            onResizeEnded()
                        }
                )
            }
        }
        .frame(
            width: size.width,
            height: size.height
        )
        .position(position)
        .offset(
            x: editMode ? liveDragTranslation.width : 0,
            y: editMode ? liveDragTranslation.height : 0
        )
        .gesture(
            DragGesture(minimumDistance: 1)
                .updating(
                    $liveDragTranslation
                ) { value, state, _ in

                    guard editMode,
                          resizeStart == nil
                    else {
                        return
                    }

                    state = value.translation
                }
                .onChanged { _ in

                    guard editMode,
                          resizeStart == nil
                    else {
                        return
                    }

                    if dragStart == nil {
                        dragStart = position
                    }
                }
                .onEnded { value in

                    guard editMode,
                          resizeStart == nil
                    else {
                        dragStart = nil
                        return
                    }

                    let start =
                        dragStart ?? position

                    // Commit the final location only once.
                    // Parent snapping/grid logic runs here, while the tile
                    // itself was already following the cursor via GestureState.
                    onMove(
                        CGPoint(
                            x:
                                start.x
                                + value.translation.width,
                            y:
                                start.y
                                + value.translation.height
                        )
                    )

                    dragStart = nil
                    onMoveEnded()
                }
        )
    }

    private func triggerOpenEffect() {

        onOpen()
    }
}

// MARK: - CINEMATIC MODULE LAUNCH EFFECT

private struct HUDModuleLaunchEffect:
    View {

    let mode: HUDLayoutMode
    let progress: CGFloat

    private var mainScale:
        CGFloat {

        switch mode {
        case .command:
            return 7.2
        case .orbital:
            return 6.4
        case .tactical:
            return 4.6
        case .minimal:
            return 3.4
        case .custom:
            return 2.8
        }
    }

    var body: some View {

        ZStack {

            // Bright ignition at the clicked module.
            Circle()
                .fill(
                    Color.green.opacity(
                        0.30 * Double(1 - progress)
                    )
                )
                .frame(
                    width: 34,
                    height: 34
                )
                .scaleEffect(
                    1 + progress * 1.8
                )
                .blur(
                    radius:
                        3 + progress * 8
                )

            // Main shockwave.
            Circle()
                .stroke(
                    Color.green.opacity(
                        0.95 * Double(1 - progress)
                    ),
                    lineWidth:
                        mode == .command
                        ? 2.2
                        : 1.4
                )
                .frame(
                    width: 76,
                    height: 76
                )
                .scaleEffect(
                    0.20
                    + progress * mainScale
                )
                .shadow(
                    color:
                        Color.green.opacity(
                            0.85 * Double(1 - progress)
                        ),
                    radius: 10
                )

            // Secondary wave delayed behind the first one.
            Circle()
                .stroke(
                    Color.green.opacity(
                        0.56 * Double(1 - progress)
                    ),
                    lineWidth: 1
                )
                .frame(
                    width: 58,
                    height: 58
                )
                .scaleEffect(
                    0.16
                    + progress
                    * max(
                        1,
                        mainScale - 1.2
                    )
                )
                .opacity(
                    progress < 0.10
                    ? 0
                    : 1
                )

            if mode == .command {

                // COMMAND mode gets the aggressive "impact" cross.
                Rectangle()
                    .fill(
                        Color.green.opacity(
                            0.78 * Double(1 - progress)
                        )
                    )
                    .frame(
                        width:
                            36
                            + progress * 360,
                        height: 1
                    )

                Rectangle()
                    .fill(
                        Color.green.opacity(
                            0.78 * Double(1 - progress)
                        )
                    )
                    .frame(
                        width: 1,
                        height:
                            36
                            + progress * 360
                    )

                Circle()
                    .trim(
                        from: 0.05,
                        to: 0.82
                    )
                    .stroke(
                        Color.green.opacity(
                            0.88 * Double(1 - progress)
                        ),
                        style:
                            StrokeStyle(
                                lineWidth: 1.4,
                                lineCap: .round,
                                dash: [8, 5]
                            )
                    )
                    .frame(
                        width: 92,
                        height: 92
                    )
                    .scaleEffect(
                        0.25
                        + progress * 4.2
                    )
                    .rotationEffect(
                        .degrees(
                            Double(progress) * 260
                        )
                    )
            }

            if mode == .orbital {

                // ORBITAL mode feels like an energy packet entering an orbit.
                Circle()
                    .trim(
                        from: 0.06,
                        to: 0.70
                    )
                    .stroke(
                        Color.green.opacity(
                            0.92 * Double(1 - progress)
                        ),
                        style:
                            StrokeStyle(
                                lineWidth: 1.8,
                                lineCap: .round,
                                dash: [10, 6]
                            )
                    )
                    .frame(
                        width: 110,
                        height: 110
                    )
                    .scaleEffect(
                        0.32
                        + progress * 4.8
                    )
                    .rotationEffect(
                        .degrees(
                            -40
                            + Double(progress) * 420
                        )
                    )
                    .shadow(
                        color:
                            Color.green.opacity(
                                0.70 * Double(1 - progress)
                            ),
                        radius: 7
                    )
            }
        }
        .compositingGroup()
    }
}

// MARK: - MODULE BUTTON

struct ModuleButton:
    View {

    let module:
        JarvisModule

    let selected:
        Bool

    var customSize:
        CGSize = CGSize(
            width: 185,
            height: 48
        )

    let action:
        () -> Void

    @State private var hover =
        false

    var body: some View {

        Button(
            action: action
        ) {

            HStack(
                spacing: 10
            ) {

                ZStack {

                    RoundedRectangle(
                        cornerRadius: 5
                    )
                    .fill(
                        Color.green
                            .opacity(
                                selected
                                ? 0.12
                                : 0.035
                            )
                    )

                    RoundedRectangle(
                        cornerRadius: 5
                    )
                    .stroke(
                        Color.green
                            .opacity(
                                selected
                                ? 0.65
                                : (
                                    hover
                                    ? 0.72
                                    : 0.34
                                )
                            ),
                        lineWidth:
                            selected
                            ? 1
                            : 0.7
                    )

                    Image(
                        systemName:
                            module.symbol
                    )
                    .font(
                        .system(
                            size: 13,
                            weight: .light
                        )
                    )
                    .foregroundStyle(
                        Color.green
                            .opacity(
                                selected
                                ? 1
                                : 0.68
                            )
                    )
                }
                .frame(
                    width: 34,
                    height: 34
                )

                VStack(
                    alignment: .leading,
                    spacing: 2
                ) {

                    Text(
                        module.rawValue
                    )
                    .font(
                        .system(
                            size: 9,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green
                            .opacity(
                                selected
                                ? 1
                                : 0.94
                            )
                    )

                    Text(
                        module.subtitle
                    )
                    .font(
                        .system(
                            size: 7,
                            weight: .medium,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green
                            .opacity(0.68)
                    )
                }

                Spacer()

                Rectangle()
                    .fill(
                        Color.green
                            .opacity(
                                selected
                                ? 0.7
                                : 0.18
                            )
                    )
                    .frame(
                        width: 13,
                        height: 1
                    )
            }
            .padding(
                .horizontal,
                9
            )
            .frame(
                width: customSize.width,
                height: customSize.height
            )
            .background(
                Color.black
                    .opacity(0.82)
            )
            .overlay(

                RoundedRectangle(
                    cornerRadius: 6
                )
                .stroke(
                    Color.green
                        .opacity(
                            selected
                            ? 0.30
                            : 0.08
                        ),
                    lineWidth:
                        0.7
                )
            )
        }
        .buttonStyle(
            .plain
        )
        .onHover {
            hovering in

            withAnimation(
                .easeOut(
                    duration: 0.15
                )
            ) {
                hover =
                    hovering
            }
        }
        .scaleEffect(
            hover
            ? 1.025
            : 1
        )
    }
}

// MARK: - CONNECTION LINE

struct HUDConnectionLine:
    View {

    let start:
        CGPoint

    let end:
        CGPoint

    var body: some View {

        Path {
            path in

            path.move(
                to: start
            )

            let middleX =
                (
                    start.x
                    + end.x
                ) / 2

            path.addLine(
                to:
                    CGPoint(
                        x: middleX,
                        y: start.y
                    )
            )

            path.addLine(
                to:
                    CGPoint(
                        x: middleX,
                        y: end.y
                    )
            )

            path.addLine(
                to: end
            )
        }
        .stroke(
            Color.green
                .opacity(0.08),
            style:
                StrokeStyle(
                    lineWidth: 0.7,
                    lineCap: .square
                )
        )
    }
}

// MARK: - TEXT STYLES

extension View {

    func hudTopText()
        -> some View {

        self
            .font(
                .system(
                    size: 8,
                    weight: .medium,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green
                    .opacity(0.48)
            )
    }

    func hudBottomText()
        -> some View {

        self
            .font(
                .system(
                    size: 6.5,
                    weight: .medium,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green
                    .opacity(0.36)
            )
    }
}