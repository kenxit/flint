import SwiftUI

struct RadialCommandMenu: View {

    let isVisible: Bool
    let onClose: () -> Void
    let onOpenExtended: () -> Void
    let onSelect: (JarvisModule) -> Void

    @State private var hovered: JarvisModule?
    @State private var pulse = false
    @State private var ringRotation = 0.0

    private let modules: [JarvisModule] = [
        .voice, .vision, .chat, .study,
        .files, .system, .world, .commands
    ]

    private let radius: CGFloat = 205

    var body: some View {

        ZStack {

            Color.black.opacity(isVisible ? 0.16 : 0)
                .contentShape(Rectangle())
                .onTapGesture {
                    onClose()
                }

            Circle()
                .stroke(
                    Color.green.opacity(0.055),
                    lineWidth: 1
                )
                .frame(width: 520, height: 520)
                .scaleEffect(isVisible ? 1 : 0.30)
                .opacity(isVisible ? 1 : 0)

            Circle()
                .trim(from: 0.06, to: 0.94)
                .stroke(
                    Color.green.opacity(0.18),
                    style: StrokeStyle(
                        lineWidth: 1,
                        dash: [2, 9]
                    )
                )
                .frame(width: 440, height: 440)
                .rotationEffect(.degrees(ringRotation))
                .opacity(isVisible ? 1 : 0)

            Circle()
                .stroke(
                    Color.green.opacity(
                        pulse ? 0.16 : 0.07
                    ),
                    lineWidth: 1
                )
                .frame(
                    width: pulse ? 330 : 312,
                    height: pulse ? 330 : 312
                )

            ForEach(
                Array(modules.enumerated()),
                id: \.element.id
            ) { index, module in

                radialButton(
                    module: module,
                    index: index
                )
            }

            centerCore
        }
        .frame(width: 900, height: 700)
        .onAppear {

            withAnimation(
                .linear(duration: 18)
                .repeatForever(autoreverses: false)
            ) {
                ringRotation = 360
            }

            withAnimation(
                .easeInOut(duration: 1.1)
                .repeatForever(autoreverses: true)
            ) {
                pulse = true
            }
        }
    }

    private var centerCore: some View {

        Button {
            onOpenExtended()
        } label: {

            ZStack {

                Circle()
                    .fill(Color.black.opacity(0.94))
                    .frame(width: 150, height: 150)

                Circle()
                    .stroke(
                        Color.green.opacity(0.22),
                        lineWidth: 1
                    )
                    .frame(width: 150, height: 150)

                Circle()
                    .stroke(
                        Color.green.opacity(
                            pulse ? 0.46 : 0.18
                        ),
                        lineWidth: 1
                    )
                    .frame(
                        width: pulse ? 126 : 118,
                        height: pulse ? 126 : 118
                    )

                VStack(spacing: 6) {

                    Image(
                        systemName: "circle.grid.cross"
                    )
                    .font(
                        .system(
                            size: 25,
                            weight: .light
                        )
                    )

                    Text("J.A.R.V.I.S")
                        .font(
                            .system(
                                size: 10,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .tracking(2)

                    Text("EXTENDED HUD")
                        .font(
                            .system(
                                size: 6,
                                weight: .semibold,
                                design: .monospaced
                            )
                        )
                        .tracking(1.3)
                        .opacity(0.58)
                }
                .foregroundStyle(
                    Color.green.opacity(0.92)
                )
            }
            .shadow(
                color: Color.green.opacity(
                    pulse ? 0.22 : 0.10
                ),
                radius: pulse ? 24 : 12
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isVisible ? 1 : 0.55)
        .opacity(isVisible ? 1 : 0)
        .animation(
            .spring(
                response: 0.42,
                dampingFraction: 0.76
            ),
            value: isVisible
        )
        .help("Open Extended Command HUD")
    }

    @ViewBuilder
    private func radialButton(
        module: JarvisModule,
        index: Int
    ) -> some View {

        let angle =
            -Double.pi / 2
            + Double(index)
            / Double(modules.count)
            * Double.pi * 2

        let targetX =
            cos(angle) * radius

        let targetY =
            sin(angle) * radius

        let active =
            hovered == module

        Button {
            onSelect(module)
        } label: {

            HStack(spacing: 8) {

                ZStack {

                    Circle()
                        .fill(
                            Color.green.opacity(
                                active ? 0.13 : 0.045
                            )
                        )
                        .frame(width: 36, height: 36)

                    Circle()
                        .stroke(
                            Color.green.opacity(
                                active ? 0.58 : 0.18
                            ),
                            lineWidth: 1
                        )
                        .frame(width: 36, height: 36)

                    Image(systemName: module.symbol)
                        .font(
                            .system(
                                size: 14,
                                weight: .medium
                            )
                        )
                }

                if active {

                    VStack(
                        alignment: .leading,
                        spacing: 2
                    ) {

                        Text(module.rawValue)
                            .font(
                                .system(
                                    size: 9,
                                    weight: .bold,
                                    design: .monospaced
                                )
                            )

                        Text(module.subtitle)
                            .font(
                                .system(
                                    size: 6,
                                    weight: .medium,
                                    design: .monospaced
                                )
                            )
                            .opacity(0.48)
                    }
                    .transition(
                        .opacity.combined(
                            with: .move(edge: .leading)
                        )
                    )
                }
            }
            .foregroundStyle(
                Color.green.opacity(
                    active ? 1 : 0.72
                )
            )
            .padding(
                .horizontal,
                active ? 10 : 5
            )
            .frame(height: 48)
            .background(
                Capsule()
                    .fill(
                        Color.black.opacity(
                            active ? 0.94 : 0.84
                        )
                    )
            )
            .overlay(
                Capsule()
                    .stroke(
                        Color.green.opacity(
                            active ? 0.42 : 0.10
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color.green.opacity(
                    active ? 0.22 : 0.04
                ),
                radius: active ? 12 : 4
            )
        }
        .buttonStyle(.plain)
        .onHover { inside in

            withAnimation(
                .easeOut(duration: 0.16)
            ) {
                if inside {
                    hovered = module
                } else if hovered == module {
                    hovered = nil
                }
            }
        }
        .offset(
            x: isVisible ? targetX : 0,
            y: isVisible ? targetY : 0
        )
        .scaleEffect(
            isVisible ? 1 : 0.20
        )
        .opacity(
            isVisible ? 1 : 0
        )
        .animation(
            .spring(
                response: 0.46,
                dampingFraction: 0.72
            )
            .delay(
                Double(index) * 0.025
            ),
            value: isVisible
        )
    }
}
