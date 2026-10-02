import SwiftUI
import AppKit

@MainActor
final class JarvisModuleWindowManager: NSObject, NSWindowDelegate {

    static let shared = JarvisModuleWindowManager()

    private var moduleWindows:
        [JarvisModule: NSPanel] = [:]

    private override init() {
        super.init()
    }

    func open(
        _ module: JarvisModule
    ) {

        switch module {

        case .vision:
            openModule(
                .vision,
                makePanel: makeVisionPanel
            )

        case .chat:
            openModule(
                .chat,
                makePanel: makeChatPanel
            )

        case .system:
            openModule(
                .system,
                makePanel: makeSystemPanel
            )

        default:
            return
        }
    }

    func close(
        _ module: JarvisModule
    ) {

        moduleWindows[module]?
            .orderOut(nil)

        JarvisContextCore
            .shared
            .moduleClosed(
                module
            )
    }

    func minimize(
        _ module: JarvisModule
    ) {
        moduleWindows[module]?
            .miniaturize(nil)
    }

    private func openModule(
        _ module: JarvisModule,
        makePanel: () -> NSPanel
    ) {

        let panel: NSPanel

        if let existing =
            moduleWindows[module] {

            panel = existing

        } else {

            panel = makePanel()

            moduleWindows[module] =
                panel
        }

        if panel.isMiniaturized {
            panel.deminiaturize(nil)
        }

        panel.makeKeyAndOrderFront(nil)

        JarvisContextCore
            .shared
            .moduleOpened(
                module
            )
    }

    func windowDidBecomeKey(
        _ notification: Notification
    ) {

        guard
            let panel =
                notification.object
                as? NSPanel,
            let module =
                module(
                    for: panel
                )
        else {
            return
        }

        JarvisContextCore
            .shared
            .moduleFocused(
                module
            )
    }

    func windowWillClose(
        _ notification: Notification
    ) {

        guard
            let panel =
                notification.object
                as? NSPanel,
            let module =
                module(
                    for: panel
                )
        else {
            return
        }

        JarvisContextCore
            .shared
            .moduleClosed(
                module
            )
    }

    private func module(
        for panel: NSPanel
    ) -> JarvisModule? {

        moduleWindows
            .first {
                $0.value === panel
            }?
            .key
    }

    private func makeVisionPanel()
        -> NSPanel {

        makePanel(
            module: .vision,
            size:
                NSSize(
                    width: 760,
                    height: 620
                ),
            minSize:
                NSSize(
                    width: 620,
                    height: 500
                ),
            maxSize:
                NSSize(
                    width: 1000,
                    height: 820
                ),
            rootView:
                AnyView(
                    DetachedVisionWindow()
                )
        )
    }

    private func makeChatPanel()
        -> NSPanel {

        makePanel(
            module: .chat,
            size:
                NSSize(
                    width: 650,
                    height: 560
                ),
            minSize:
                NSSize(
                    width: 500,
                    height: 420
                ),
            maxSize:
                NSSize(
                    width: 900,
                    height: 780
                ),
            rootView:
                AnyView(
                    DetachedChatWindow()
                )
        )
    }

    private func makeSystemPanel()
        -> NSPanel {

        makePanel(
            module: .system,
            size:
                NSSize(
                    width: 620,
                    height: 650
                ),
            minSize:
                NSSize(
                    width: 520,
                    height: 540
                ),
            maxSize:
                NSSize(
                    width: 900,
                    height: 850
                ),
            rootView:
                AnyView(
                    DetachedSystemWindow()
                )
        )
    }


    private func makePanel(
        module: JarvisModule,
        size: NSSize,
        minSize: NSSize,
        maxSize: NSSize,
        rootView: AnyView
    ) -> NSPanel {

        let panel =
            JarvisDetachedPanel(
                contentRect:
                    NSRect(
                        x: 0,
                        y: 0,
                        width: size.width,
                        height: size.height
                    ),
                styleMask: [
                    .titled,
                    .closable,
                    .miniaturizable,
                    .resizable,
                    .fullSizeContentView
                ],
                backing: .buffered,
                defer: false
            )

        panel.title =
            "JARVIS // \(module.rawValue)"

        panel.titleVisibility =
            .hidden

        panel.titlebarAppearsTransparent =
            true

        panel.isOpaque =
            false

        panel.backgroundColor =
            .clear

        panel.hasShadow =
            true

        panel.level =
            .floating

        panel.hidesOnDeactivate =
            false

        panel.isMovable =
            true

        panel.isMovableByWindowBackground =
            true

        panel.isReleasedWhenClosed =
            false

        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary
        ]

        panel.minSize =
            minSize

        panel.maxSize =
            maxSize

        panel.delegate =
            self

        panel.contentView =
            NSHostingView(
                rootView:
                    rootView
            )

        placeNewPanel(
            panel,
            module: module,
            size: size
        )

        return panel
    }

    private func placeNewPanel(
        _ panel: NSPanel,
        module: JarvisModule,
        size: NSSize
    ) {

        guard let screen =
            NSScreen.main else {
            return
        }

        let visible =
            screen.visibleFrame

        let offsetX:
            CGFloat

        let offsetY:
            CGFloat

        switch module {

        case .vision:
            offsetX = -150
            offsetY = 55

        case .chat:
            offsetX = 150
            offsetY = -35

        case .system:
            offsetX = 0
            offsetY = 80

        default:
            offsetX = 0
            offsetY = 0
        }

        var origin =
            NSPoint(
                x:
                    visible.midX
                    - size.width / 2
                    + offsetX,

                y:
                    visible.midY
                    - size.height / 2
                    + offsetY
            )

        origin.x =
            min(
                max(
                    origin.x,
                    visible.minX
                ),
                visible.maxX
                - size.width
            )

        origin.y =
            min(
                max(
                    origin.y,
                    visible.minY
                ),
                visible.maxY
                - size.height
            )

        panel.setFrameOrigin(
            origin
        )
    }
}


final class JarvisDetachedPanel:
    NSPanel {

    override var canBecomeKey:
        Bool {
        true
    }

    override var canBecomeMain:
        Bool {
        true
    }
}


private struct DetachedVisionWindow:
    View {

    var body: some View {

        DetachedModuleShell(
            module: .vision,
            subtitle:
                "DETACHED MODULE // ACTIVE",
            content:
                AnyView(
                    VisionModuleControlPanel()
                )
        )
    }
}


private struct DetachedChatWindow:
    View {

    var body: some View {

        DetachedModuleShell(
            module: .chat,
            subtitle:
                "DETACHED MODULE // ACTIVE",
            content:
                AnyView(
                    ChatModuleControlPanel()
                )
        )
    }
}


private struct DetachedSystemWindow:
    View {

    var body: some View {

        DetachedModuleShell(
            module: .system,
            subtitle:
                "DETACHED MODULE // LIVE TELEMETRY",
            content:
                AnyView(
                    SystemModuleControlPanel()
                )
        )
    }
}


private struct DetachedModuleShell:
    View {

    let module:
        JarvisModule

    let subtitle:
        String

    let content:
        AnyView

    var body: some View {

        ZStack {

            RoundedRectangle(
                cornerRadius: 16
            )
            .fill(
                Color.black.opacity(0.975)
            )

            RoundedRectangle(
                cornerRadius: 16
            )
            .stroke(
                Color.green.opacity(0.24),
                lineWidth: 1
            )
            .shadow(
                color:
                    Color.green.opacity(0.15),
                radius: 12
            )

            VStack(
                spacing: 0
            ) {

                detachedHeader

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                .clear,
                                Color.green.opacity(0.25),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(
                        height: 1
                    )
                    .padding(
                        .horizontal,
                        18
                    )

                content
                    .frame(
                        maxWidth:
                            .infinity,
                        maxHeight:
                            .infinity
                    )
                    .padding(
                        .horizontal,
                        14
                    )
                    .padding(
                        .bottom,
                        10
                    )
            }
        }
        .padding(6)
    }

    private var detachedHeader:
        some View {

        HStack(
            spacing: 10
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
                    radius: 4
                )

            Image(
                systemName:
                    module.symbol
            )
            .font(
                .system(
                    size: 11,
                    weight: .semibold
                )
            )

            VStack(
                alignment: .leading,
                spacing: 1
            ) {

                Text(
                    module.rawValue
                )
                .font(
                    .system(
                        size: 10,
                        weight: .bold,
                        design: .monospaced
                    )
                )

                Text(
                    subtitle
                )
                .font(
                    .system(
                        size: 6.5,
                        weight: .medium,
                        design: .monospaced
                    )
                )
                .opacity(0.48)
            }

            Spacer()

            Text(
                "MULTITASK"
            )
            .font(
                .system(
                    size: 6.5,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.45)
            )

            Button {

                JarvisModuleWindowManager
                    .shared
                    .minimize(module)

            } label: {

                Image(
                    systemName:
                        "minus"
                )
                .frame(
                    width: 24,
                    height: 22
                )
                .contentShape(
                    Rectangle()
                )
            }
            .buttonStyle(.plain)
            .help(
                "Minimize \(module.rawValue)"
            )

            Button {

                JarvisModuleWindowManager
                    .shared
                    .close(module)

            } label: {

                Image(
                    systemName:
                        "xmark"
                )
                .frame(
                    width: 24,
                    height: 22
                )
                .contentShape(
                    Rectangle()
                )
            }
            .buttonStyle(.plain)
            .help(
                "Close \(module.rawValue)"
            )
        }
        .font(
            .system(
                size: 9,
                weight: .semibold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            Color.green.opacity(0.85)
        )
        .padding(
            .horizontal,
            18
        )
        .padding(
            .top,
            12
        )
        .padding(
            .bottom,
            9
        )
    }
}
