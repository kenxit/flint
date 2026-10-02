import SwiftUI

struct SystemModuleControlPanel: View {

    @ObservedObject private var telemetry =
        SystemTelemetryStore.shared

    @ObservedObject private var monitor =
        SystemTelemetryStore.shared.monitor

    @State private var selectedRange:
        SystemTelemetryRange = .live

    @State private var hoveredCPU:
        SystemTelemetryBucket?

    @State private var hoveredMemory:
        SystemTelemetryBucket?

    var body: some View {

        VStack(spacing: 10) {

            tacticalHeader

            HStack(spacing: 10) {

                tacticalMetricCard(
                    title: "CPU LOAD",
                    value:
                        "\(Int(monitor.cpuUsage.rounded()))%",
                    symbol: "cpu",
                    progress:
                        monitor.cpuUsage / 100
                )

                tacticalMetricCard(
                    title: "MEMORY",
                    value:
                        "\(Int(monitor.memoryUsage.rounded()))%",
                    symbol: "memorychip",
                    progress:
                        monitor.memoryUsage / 100
                )
            }

            HStack(spacing: 10) {

                tacticalMetricCard(
                    title: "BATTERY",
                    value:
                        "\(monitor.batteryLevel)%",
                    symbol:
                        monitor.isCharging
                        ? "bolt.fill"
                        : "battery.75percent",
                    progress:
                        Double(
                            monitor.batteryLevel
                        ) / 100
                )

                statusCard
            }

            rangeSelector

            telemetryGraph(
                title: "CPU // \(selectedRange.rawValue)",
                metric: .cpu,
                hovered:
                    $hoveredCPU
            )

            telemetryGraph(
                title: "MEMORY // \(selectedRange.rawValue)",
                metric: .memory,
                hovered:
                    $hoveredMemory
            )

            Spacer(minLength: 0)

            HStack {

                Text("LOCAL TELEMETRY")

                Spacer()

                Text(
                    selectedRange.footerLabel
                )

                Text("//")

                Text("RECORDING")
            }
            .font(
                .system(
                    size: 8,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.48)
            )
        }
        .padding(18)
        .background(
            Color.black.opacity(0.94)
        )
    }

    private var tacticalHeader:
        some View {

        HStack {

            VStack(
                alignment: .leading,
                spacing: 3
            ) {

                Text("SYSTEM CORE")
                    .font(
                        .system(
                            size: 12,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(.green)

                Text(
                    "LOCAL HARDWARE TELEMETRY // CONTINUOUS HISTORY"
                )
                .font(
                    .system(
                        size: 8,
                        weight: .semibold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.45)
                )
            }

            Spacer()

            Circle()
                .fill(.green)
                .frame(
                    width: 6,
                    height: 6
                )
                .shadow(
                    color: .green,
                    radius: 4
                )

            Text("RECORDING")
                .font(
                    .system(
                        size: 9,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.8)
                )
        }
    }

    private var rangeSelector:
        some View {

        HStack(spacing: 7) {

            Text("TIME SCALE")
                .font(
                    .system(
                        size: 7,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.36)
                )

            Spacer()

            ForEach(
                SystemTelemetryRange.allCases
            ) { range in

                Button {

                    hoveredCPU = nil
                    hoveredMemory = nil

                    withAnimation(
                        .easeInOut(
                            duration: 0.16
                        )
                    ) {
                        selectedRange =
                            range
                    }

                } label: {

                    Text(range.rawValue)
                        .font(
                            .system(
                                size: 7.5,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            selectedRange == range
                            ? Color.black
                            : Color.green.opacity(
                                0.58
                            )
                        )
                        .padding(
                            .horizontal,
                            10
                        )
                        .frame(
                            height: 22
                        )
                        .background(
                            selectedRange == range
                            ? Color.green.opacity(
                                0.82
                            )
                            : Color.green.opacity(
                                0.025
                            )
                        )
                        .overlay(
                            RoundedRectangle(
                                cornerRadius: 4
                            )
                            .stroke(
                                Color.green.opacity(
                                    selectedRange == range
                                    ? 0.72
                                    : 0.12
                                ),
                                lineWidth: 1
                            )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private enum GraphMetric {
        case cpu
        case memory
    }

    private func telemetryGraph(
        title: String,
        metric: GraphMetric,
        hovered:
            Binding<SystemTelemetryBucket?>
    ) -> some View {

        let buckets =
            telemetry.buckets(
                for: selectedRange
            )

        let current =
            metric == .cpu
            ? monitor.cpuUsage
            : monitor.memoryUsage

        return VStack(
            alignment: .leading,
            spacing: 7
        ) {

            HStack {

                Text(title)
                    .font(
                        .system(
                            size: 9,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.62)
                    )

                Spacer()

                if let bucket =
                        hovered.wrappedValue {

                    hoverSummary(
                        bucket: bucket,
                        metric: metric
                    )

                } else {

                    Text(
                        String(
                            format:
                                "%3.0f%%",
                            current
                        )
                    )
                    .font(
                        .system(
                            size: 8,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.76)
                    )
                }
            }

            HStack(
                alignment: .top,
                spacing: 7
            ) {

                yAxis

                VStack(spacing: 4) {

                    GeometryReader { proxy in

                        ZStack {

                            graphGrid

                            HStack(
                                alignment: .bottom,
                                spacing: 1
                            ) {

                                ForEach(
                                    buckets
                                ) { bucket in

                                    let value =
                                        metric == .cpu
                                        ? bucket.cpu
                                        : bucket.memory

                                    Rectangle()
                                        .fill(
                                            bucket.hasData
                                            ? Color.green.opacity(
                                                hovered.wrappedValue?.id
                                                    == bucket.id
                                                ? 0.98
                                                : spikeOpacity(
                                                    for: value
                                                )
                                            )
                                            : Color.green.opacity(
                                                0.035
                                            )
                                        )
                                        .frame(
                                            maxWidth:
                                                .infinity
                                        )
                                        .frame(
                                            height:
                                                bucket.hasData
                                                ? max(
                                                    1,
                                                    proxy.size.height
                                                    * CGFloat(
                                                        min(
                                                            max(
                                                                value / 100,
                                                                0
                                                            ),
                                                            1
                                                        )
                                                    )
                                                )
                                                : 1
                                        )
                                        .contentShape(
                                            Rectangle()
                                        )
                                        .onHover {
                                            inside in

                                            hovered.wrappedValue =
                                                inside
                                                ? bucket
                                                : (
                                                    hovered
                                                        .wrappedValue?
                                                        .id
                                                    == bucket.id
                                                    ? nil
                                                    : hovered
                                                        .wrappedValue
                                                )
                                        }
                                        .help(
                                            tooltipText(
                                                bucket:
                                                    bucket,
                                                metric:
                                                    metric
                                            )
                                        )
                                }
                            }
                            .frame(
                                maxWidth:
                                    .infinity,
                                maxHeight:
                                    .infinity,
                                alignment:
                                    .bottom
                            )
                        }
                    }
                    .frame(height: 95)

                    xAxis
                }
            }
        }
        .padding(10)
        .background(
            Color.green.opacity(0.012)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                Color.green.opacity(0.10),
                lineWidth: 1
            )
        )
    }

    private var yAxis:
        some View {

        VStack(
            alignment: .trailing,
            spacing: 0
        ) {

            ForEach(
                [100, 80, 60, 40, 20, 0],
                id: \.self
            ) { value in

                Text("\(value)%")
                    .font(
                        .system(
                            size: 6.5,
                            weight: .medium,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.34)
                    )

                if value != 0 {
                    Spacer()
                }
            }
        }
        .frame(
            width: 30,
            height: 95
        )
    }

    private var graphGrid:
        some View {

        GeometryReader { proxy in

            ZStack {

                Path { path in

                    for index in 0...5 {

                        let y =
                            proxy.size.height
                            * CGFloat(index)
                            / 5

                        path.move(
                            to:
                                CGPoint(
                                    x: 0,
                                    y: y
                                )
                        )

                        path.addLine(
                            to:
                                CGPoint(
                                    x:
                                        proxy.size.width,
                                    y: y
                                )
                        )
                    }
                }
                .stroke(
                    Color.green.opacity(0.075),
                    lineWidth: 0.5
                )

                Path { path in

                    for index in 0...4 {

                        let x =
                            proxy.size.width
                            * CGFloat(index)
                            / 4

                        path.move(
                            to:
                                CGPoint(
                                    x: x,
                                    y: 0
                                )
                        )

                        path.addLine(
                            to:
                                CGPoint(
                                    x: x,
                                    y:
                                        proxy.size.height
                                )
                        )
                    }
                }
                .stroke(
                    Color.green.opacity(0.045),
                    lineWidth: 0.5
                )
            }
        }
    }

    private var xAxis:
        some View {

        HStack {

            switch selectedRange {

            case .live:

                Text("-45s")
                Spacer()
                Text("-30s")
                Spacer()
                Text("-15s")
                Spacer()
                Text("NOW")

            case .fifteenMinutes:

                Text("-15m")
                Spacer()
                Text("-10m")
                Spacer()
                Text("-5m")
                Spacer()
                Text("NOW")

            case .oneHour:

                Text("-1h")
                Spacer()
                Text("-45m")
                Spacer()
                Text("-30m")
                Spacer()
                Text("-15m")
                Spacer()
                Text("NOW")
            }
        }
        .font(
            .system(
                size: 6.5,
                weight: .medium,
                design: .monospaced
            )
        )
        .foregroundStyle(
            Color.green.opacity(0.30)
        )
    }

    @ViewBuilder
    private func hoverSummary(
        bucket: SystemTelemetryBucket,
        metric: GraphMetric
    ) -> some View {

        let value =
            metric == .cpu
            ? bucket.cpu
            : bucket.memory

        HStack(spacing: 8) {

            Text(
                timeLabel(
                    for: bucket
                )
            )

            Text("//")

            Text(
                bucket.hasData
                ? String(
                    format:
                        selectedRange
                            == .live
                        ? "%.1f%%"
                        : "AVG %.1f%%",
                    value
                )
                : "NO DATA"
            )
        }
        .font(
            .system(
                size: 7.5,
                weight: .bold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            Color.green.opacity(0.82)
        )
    }

    private func tooltipText(
        bucket: SystemTelemetryBucket,
        metric: GraphMetric
    ) -> String {

        let name =
            metric == .cpu
            ? "CPU"
            : "RAM"

        guard bucket.hasData else {

            return
                "\(timeLabel(for: bucket))\nNO DATA"
        }

        let value =
            metric == .cpu
            ? bucket.cpu
            : bucket.memory

        let prefix =
            selectedRange == .live
            ? ""
            : "AVG "

        return
            "\(timeLabel(for: bucket))\n\(prefix)\(name): \(String(format: "%.1f", value))%"
    }

    private func timeLabel(
        for bucket:
            SystemTelemetryBucket
    ) -> String {

        let formatter =
            DateFormatter()

        formatter.locale =
            Locale(identifier: "en_US_POSIX")

        formatter.dateFormat =
            selectedRange == .live
            ? "HH:mm:ss"
            : "HH:mm"

        if selectedRange == .live {
            return formatter.string(
                from: bucket.end
            )
        }

        let start =
            formatter.string(
                from: bucket.start
            )

        let end =
            formatter.string(
                from: bucket.end
            )

        return "\(start)–\(end)"
    }

    private func spikeOpacity(
        for sample: Double
    ) -> Double {

        let normalized =
            min(
                max(
                    sample / 100,
                    0
                ),
                1
            )

        return
            0.32
            + normalized * 0.62
    }

    private func tacticalMetricCard(
        title: String,
        value: String,
        symbol: String,
        progress: Double
    ) -> some View {

        VStack(
            alignment: .leading,
            spacing: 8
        ) {

            HStack {

                Image(
                    systemName: symbol
                )

                Text(title)

                Spacer()
            }
            .font(
                .system(
                    size: 10,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.72)
            )

            Text(value)
                .font(
                    .system(
                        size: 24,
                        weight: .light,
                        design: .monospaced
                    )
                )
                .foregroundStyle(.green)

            GeometryReader { proxy in

                ZStack(
                    alignment: .leading
                ) {

                    Rectangle()
                        .fill(
                            Color.green.opacity(
                                0.08
                            )
                        )

                    Rectangle()
                        .fill(
                            Color.green.opacity(
                                0.72
                            )
                        )
                        .frame(
                            width:
                                proxy.size.width
                                * min(
                                    max(
                                        progress,
                                        0
                                    ),
                                    1
                                )
                        )
                }
            }
            .frame(height: 3)
        }
        .padding(12)
        .frame(
            maxWidth: .infinity
        )
        .background(
            Color.green.opacity(0.018)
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

    private var statusCard:
        some View {

        VStack(
            alignment: .leading,
            spacing: 8
        ) {

            Text("SYSTEM STATUS")
                .font(
                    .system(
                        size: 10,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.72)
                )

            statusRow(
                "NETWORK",
                monitor.isOnline
                ? "ONLINE"
                : "OFFLINE"
            )

            statusRow(
                "POWER",
                monitor.isCharging
                ? "AC / CHARGING"
                : "BATTERY"
            )

            statusRow(
                "CORE",
                "NOMINAL"
            )
        }
        .padding(12)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            Color.green.opacity(0.018)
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

    private func statusRow(
        _ name: String,
        _ value: String
    ) -> some View {

        HStack {

            Text(name)
                .foregroundStyle(
                    Color.green.opacity(0.48)
                )

            Spacer()

            Text(value)
                .foregroundStyle(.green)
        }
        .font(
            .system(
                size: 9,
                weight: .semibold,
                design: .monospaced
            )
        )
    }
}
