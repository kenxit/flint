import SwiftUI
import AppKit

@MainActor
final class StartupHUDWindow: NSPanel {

    init() {

        let size =
            NSSize(
                width: 680,
                height: 260
            )

        super.init(
            contentRect:
                NSRect(
                    x: 0,
                    y: 0,
                    width: size.width,
                    height: size.height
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

        level = .floating

        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false

        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary
        ]

        contentView =
            NSHostingView(
                rootView:
                    StartupHUDView()
            )

        centerOnMainScreen()
    }

    func showCinematic() {

        centerOnMainScreen()

        alphaValue = 1.0
        orderFrontRegardless()

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 3.35
        ) { [weak self] in

            guard let self else {
                return
            }

            NSAnimationContext.runAnimationGroup {
                context in

                context.duration = 0.35
                self.animator().alphaValue = 0.0

            } completionHandler: {
                [weak self] in

                self?.orderOut(nil)
            }
        }
    }

    private func centerOnMainScreen() {

        guard let screen =
                NSScreen.main
        else {
            center()
            return
        }

        let visible =
            screen.visibleFrame

        let frame =
            self.frame

        setFrameOrigin(
            NSPoint(
                x:
                    visible.midX
                    - frame.width / 2,

                y:
                    visible.midY
                    - frame.height / 2
                    + 24
            )
        )
    }
}


private struct StartupHUDView: View {

    @State private var appeared = false
    @State private var pulse = false
    @State private var sweep = false
    @State private var ready = false

    var body: some View {

        ZStack {

            RoundedRectangle(
                cornerRadius: 18,
                style: .continuous
            )
            .fill(
                Color.black.opacity(0.90)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .stroke(
                    Color.green.opacity(
                        pulse ? 0.50 : 0.20
                    ),
                    lineWidth: 1
                )
            )
            .shadow(
                color:
                    Color.green.opacity(
                        pulse ? 0.20 : 0.08
                    ),
                radius:
                    pulse ? 34 : 16
            )

            // Subtle technical grid.
            VStack(spacing: 18) {

                ForEach(
                    0..<7,
                    id: \.self
                ) { _ in

                    Rectangle()
                        .fill(
                            Color.green.opacity(0.045)
                        )
                        .frame(height: 0.5)
                }
            }
            .padding(.horizontal, 34)
            .allowsHitTesting(false)

            // Cinematic scan sweep.
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.green.opacity(0.10),
                            Color.green.opacity(0.24),
                            Color.green.opacity(0.10),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(
                    width: 120,
                    height: 190
                )
                .blur(radius: 10)
                .offset(
                    x:
                        sweep
                        ? 310
                        : -310
                )
                .opacity(
                    appeared ? 1 : 0
                )

            VStack(spacing: 16) {

                HStack(spacing: 10) {

                    Rectangle()
                        .fill(
                            Color.green.opacity(0.65)
                        )
                        .frame(
                            width: 52,
                            height: 1
                        )

                    Text("JARVIS")
                        .font(
                            .system(
                                size: 12,
                                weight: .semibold,
                                design: .monospaced
                            )
                        )
                        .tracking(4.2)
                        .foregroundStyle(
                            Color.green.opacity(0.75)
                        )

                    Rectangle()
                        .fill(
                            Color.green.opacity(0.65)
                        )
                        .frame(
                            width: 52,
                            height: 1
                        )
                }

                HStack(spacing: 14) {

                    ZStack {

                        Circle()
                            .stroke(
                                Color.green.opacity(0.22),
                                lineWidth: 1
                            )
                            .frame(
                                width: 26,
                                height: 26
                            )

                        Circle()
                            .fill(
                                Color.green.opacity(
                                    pulse ? 1.0 : 0.50
                                )
                            )
                            .frame(
                                width: 8,
                                height: 8
                            )
                            .shadow(
                                color: .green,
                                radius:
                                    pulse ? 12 : 4
                            )
                    }

                    Text("SYSTEM ONLINE")
                        .font(
                            .system(
                                size: 28,
                                weight: .medium,
                                design: .monospaced
                            )
                        )
                        .tracking(3.2)
                        .foregroundStyle(
                            Color.green.opacity(
                                pulse ? 1.0 : 0.72
                            )
                        )
                        .shadow(
                            color:
                                Color.green.opacity(
                                    pulse ? 0.80 : 0.30
                                ),
                            radius:
                                pulse ? 16 : 6
                        )
                }

                HStack(spacing: 10) {

                    statusDot(
                        label: "CORE",
                        active: true
                    )

                    statusDot(
                        label: "VOICE",
                        active: true
                    )

                    statusDot(
                        label: "CONTEXT",
                        active: true
                    )

                    statusDot(
                        label: "HUD",
                        active: ready
                    )
                }

                Text(
                    ready
                    ? "ALL SYSTEMS NOMINAL"
                    : "INITIALIZING INTERFACE..."
                )
                .font(
                    .system(
                        size: 9,
                        weight: .medium,
                        design: .monospaced
                    )
                )
                .tracking(2.0)
                .foregroundStyle(
                    Color.green.opacity(0.46)
                )
            }
            .scaleEffect(
                appeared ? 1.0 : 0.90
            )
            .opacity(
                appeared ? 1.0 : 0.0
            )
        }
        .frame(
            width: 620,
            height: 190
        )
        .onAppear {

            withAnimation(
                .timingCurve(
                    0.20,
                    0.75,
                    0.20,
                    1.0,
                    duration: 0.55
                )
            ) {
                appeared = true
            }

            withAnimation(
                .linear(duration: 1.55)
            ) {
                sweep = true
            }

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.55
            ) {

                withAnimation(
                    .easeInOut(duration: 0.55)
                    .repeatForever(
                        autoreverses: true
                    )
                ) {
                    pulse = true
                }
            }

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 1.55
            ) {

                withAnimation(
                    .easeOut(duration: 0.30)
                ) {
                    ready = true
                }
            }

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 2.75
            ) {

                withAnimation(
                    .easeInOut(duration: 0.32)
                ) {
                    appeared = false
                }
            }
        }
    }

    @ViewBuilder
    private func statusDot(
        label: String,
        active: Bool
    ) -> some View {

        HStack(spacing: 5) {

            Circle()
                .fill(
                    active
                    ? Color.green
                    : Color.green.opacity(0.20)
                )
                .frame(
                    width: 4,
                    height: 4
                )

            Text(label)
                .font(
                    .system(
                        size: 7,
                        weight: .medium,
                        design: .monospaced
                    )
                )
                .tracking(1.0)
                .foregroundStyle(
                    Color.green.opacity(
                        active ? 0.65 : 0.25
                    )
                )
        }
    }
}
