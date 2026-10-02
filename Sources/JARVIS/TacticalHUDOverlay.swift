import SwiftUI

struct LiveTacticalHUDOverlay: View {

    @StateObject private var monitor = SystemMonitor()
    @StateObject private var latency = LatencyMonitor()

    @State private var blink = false
    @State private var scanOffset: CGFloat = -70

    var body: some View {
        ZStack {

            // OUTER HUD RINGS

            Circle()
                .stroke(
                    Color.green.opacity(0.09),
                    lineWidth: 1
                )
                .frame(
                    width: 170,
                    height: 170
                )

            Circle()
                .stroke(
                    Color.green.opacity(0.05),
                    lineWidth: 1
                )
                .frame(
                    width: 188,
                    height: 188
                )

            LiveRadialTicks()
                .frame(
                    width: 196,
                    height: 196
                )

            // SCAN LINE

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.green.opacity(0.08),
                            .clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(
                    width: 150,
                    height: 18
                )
                .offset(
                    y: scanOffset
                )
                .blur(radius: 1)

            // TOP STATUS

            VStack {

                HStack(
                    spacing: 5
                ) {

                    Circle()
                        .fill(
                            monitor.isOnline
                            ? Color.green
                            : Color.gray
                        )
                        .frame(
                            width: 4,
                            height: 4
                        )
                        .shadow(
                            color:
                                monitor.isOnline
                                ? .green
                                : .clear,
                            radius: 4
                        )

                    Text("JARVIS CORE")
                        .liveHUDValue()

                    Spacer()

                    Text(
                        monitor.isOnline
                        ? "ONLINE"
                        : "OFFLINE"
                    )
                    .font(
                        .system(
                            size: 7,
                            weight: .medium,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        monitor.isOnline
                        ? Color.green.opacity(
                            blink ? 1 : 0.45
                        )
                        : Color.gray.opacity(0.7)
                    )
                }

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            // LEFT DATA

            HStack {

                VStack(
                    alignment: .leading,
                    spacing: 3
                ) {

                    Text("CPU")
                        .liveHUDLabel()

                    Text(
                        String(
                            format: "%.1f%%",
                            monitor.cpuUsage
                        )
                    )
                    .liveHUDValue()

                    LiveUsageBar(
                        value: monitor.cpuUsage
                    )

                    Text("RAM")
                        .liveHUDLabel()

                    Text(
                        String(
                            format: "%.1f%%",
                            monitor.memoryUsage
                        )
                    )
                    .liveHUDValue()

                    LiveUsageBar(
                        value: monitor.memoryUsage
                    )
                }

                Spacer()
            }
            .padding(.leading, 7)
            .offset(y: 24)

            // RIGHT DATA

            HStack {

                Spacer()

                VStack(
                    alignment: .trailing,
                    spacing: 3
                ) {

                    Text("BAT")
                        .liveHUDLabel()

                    Text(
                        "\(monitor.batteryLevel)%"
                    )
                    .liveHUDValue()

                    Rectangle()
                        .fill(
                            Color.green.opacity(0.45)
                        )
                        .frame(
                            width:
                                max(
                                    4,
                                    24 *
                                    CGFloat(
                                        monitor.batteryLevel
                                    ) / 100
                                ),
                            height: 1
                        )
                        .frame(
                            width: 24,
                            alignment: .trailing
                        )

                    Text("POWER")
                        .liveHUDLabel()

                    Text(
                        monitor.isCharging
                        ? "AC"
                        : "BAT"
                    )
                    .liveHUDValue()
                }
            }
            .padding(.trailing, 7)
            .offset(y: 24)

            // MINI PANELS

            VStack {

                HStack {

                    LiveMiniPanel(
                        title: "NET",
                        value:
                            monitor.isOnline
                            ? "LIVE"
                            : "DOWN"
                    )

                    Spacer()

                    LiveMiniPanel(
                        title: "LATENCY",
                        value:
                            latency.isReachable
                            ? "\(latency.latencyMS)MS"
                            : "--"
                    )
                }

                Spacer()

                HStack {

                    LiveMiniPanel(
                        title: "LOAD",
                        value:
                            String(
                                format: "%.0f%%",
                                monitor.cpuUsage
                            )
                    )

                    Spacer()

                    LiveMiniPanel(
                        title: "CORE",
                        value: "READY"
                    )
                }
            }
            .padding(.horizontal, 35)
            .padding(.vertical, 42)

            // BOTTOM STATUS

            VStack {

                Spacer()

                HStack {

                    Text(
                        String(
                            format: "CPU %.0f",
                            monitor.cpuUsage
                        )
                    )
                    .liveHUDTiny()

                    Spacer()

                    Text("JARVIS // SYSTEM")
                        .liveHUDTiny()

                    Spacer()

                    Text(
                        latency.isReachable
                        ? "NET \(latency.latencyMS)MS"
                        : "NET --"
                    )
                    .liveHUDTiny()
                }
            }
            .padding(.horizontal, 13)
            .padding(.bottom, 7)

            LiveHUDCorners()
        }
        .onAppear {

            withAnimation(
                .easeInOut(duration: 0.9)
                .repeatForever(
                    autoreverses: true
                )
            ) {
                blink = true
            }

            withAnimation(
                .linear(duration: 3)
                .repeatForever(
                    autoreverses: true
                )
            ) {
                scanOffset = 70
            }
        }
    }
}

// MARK: - USAGE BAR

struct LiveUsageBar: View {

    let value: Double

    var body: some View {

        ZStack(
            alignment: .leading
        ) {

            Rectangle()
                .fill(
                    Color.green.opacity(0.10)
                )
                .frame(
                    width: 24,
                    height: 1
                )

            Rectangle()
                .fill(
                    Color.green.opacity(0.55)
                )
                .frame(
                    width:
                        max(
                            1,
                            24 *
                            CGFloat(
                                min(
                                    max(
                                        value,
                                        0
                                    ),
                                    100
                                )
                            ) / 100
                        ),
                    height: 1
                )
        }
        .frame(
            width: 24,
            height: 1
        )
    }
}

// MARK: - MINI PANEL

struct LiveMiniPanel: View {

    let title: String
    let value: String

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 2
        ) {

            Text(title)
                .font(
                    .system(
                        size: 5.5,
                        weight: .regular,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.36)
                )

            Text(value)
                .font(
                    .system(
                        size: 7,
                        weight: .semibold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.72)
                )
        }
        .padding(
            .horizontal,
            5
        )
        .padding(
            .vertical,
            4
        )
        .background(
            Color.black.opacity(0.18)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 2
            )
            .stroke(
                Color.green.opacity(0.14),
                lineWidth: 0.6
            )
        )
    }
}

// MARK: - RADIAL TICKS

struct LiveRadialTicks: View {

    var body: some View {

        ZStack {

            ForEach(
                0..<48,
                id: \.self
            ) { index in

                Rectangle()
                    .fill(
                        Color.green.opacity(
                            index.isMultiple(of: 6)
                            ? 0.42
                            : 0.15
                        )
                    )
                    .frame(
                        width:
                            index.isMultiple(of: 6)
                            ? 1.2
                            : 0.6,

                        height:
                            index.isMultiple(of: 6)
                            ? 7
                            : 4
                    )
                    .offset(y: -96)
                    .rotationEffect(
                        .degrees(
                            Double(index)
                            * 7.5
                        )
                    )
            }
        }
    }
}

// MARK: - HUD CORNERS

struct LiveHUDCorners: View {

    var body: some View {

        VStack {

            HStack {

                LiveCorner()

                Spacer()

                LiveCorner()
                    .rotationEffect(
                        .degrees(90)
                    )
            }

            Spacer()

            HStack {

                LiveCorner()
                    .rotationEffect(
                        .degrees(-90)
                    )

                Spacer()

                LiveCorner()
                    .rotationEffect(
                        .degrees(180)
                    )
            }
        }
        .padding(4)
    }
}

struct LiveCorner: View {

    var body: some View {

        Path { path in

            path.move(
                to: CGPoint(
                    x: 0,
                    y: 12
                )
            )

            path.addLine(
                to: CGPoint(
                    x: 0,
                    y: 0
                )
            )

            path.addLine(
                to: CGPoint(
                    x: 12,
                    y: 0
                )
            )
        }
        .stroke(
            Color.green.opacity(0.28),
            lineWidth: 0.8
        )
        .frame(
            width: 12,
            height: 12
        )
    }
}

// MARK: - TEXT STYLES

extension View {

    func liveHUDLabel() -> some View {

        self
            .font(
                .system(
                    size: 6,
                    weight: .regular,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.42)
            )
    }

    func liveHUDValue() -> some View {

        self
            .font(
                .system(
                    size: 7,
                    weight: .medium,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.82)
            )
    }

    func liveHUDTiny() -> some View {

        self
            .font(
                .system(
                    size: 5.5,
                    weight: .regular,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.38)
            )
    }
}