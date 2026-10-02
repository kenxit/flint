import SwiftUI
import AppKit

// MARK: - VISION CONTROL PANEL

struct VisionModuleControlPanel: View {

    @ObservedObject private var vision = VisionManager.shared
    @ObservedObject private var workspace = VisionWorkspaceState.shared

    @State private var visionResponse = ""
    @State private var visionResponseState: VisionResponseState = .idle

    var body: some View {
        Group {
            switch workspace.page {
            case .overview:
                overviewPage

            case .textRecognition:
                textRecognitionPage

            case .visualQA:
                visualQAPage

            case .liveScreen:
                liveScreenPage
            }
        }
        .padding(.top, 28)
    }

    private var overviewPage: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    chooseImage()
                } label: {
                    VisionFeatureTile(
                        icon: "photo",
                        title: "IMAGE ANALYSIS",
                        subtitle: vision.isAnalyzing ? "Analyzing selected image..." : "Choose a local image or screenshot",
                        status: vision.isAnalyzing ? "ANALYZING" : "LOCAL",
                        statusKind: .local
                    )
                }
                .buttonStyle(.plain)
                .disabled(vision.isAnalyzing)

                VStack(spacing: 8) {
                    Button {
                        analyzeScreen()
                    } label: {
                        VisionFeatureTile(
                            icon: "rectangle.on.rectangle",
                            title: "SCREEN VISION",
                            subtitle:
                                vision.liveScreenVisionEnabled
                                ? "Live screen awareness active"
                                : (
                                    vision.isAnalyzing
                                    ? "Analyzing current Mac screen..."
                                    : "Analyze the current Mac screen"
                                ),
                            status:
                                vision.liveScreenVisionEnabled
                                ? "LIVE"
                                : (
                                    vision.isAnalyzing
                                    ? "ANALYZING"
                                    : "LOCAL"
                                ),
                            statusKind: .local
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(vision.isAnalyzing || vision.liveScreenVisionEnabled)

                    HStack(spacing: 8) {
                        Circle()
                            .fill(
                                vision.liveScreenVisionEnabled
                                ? Color.green
                                : Color.gray.opacity(0.45)
                            )
                            .frame(width: 6, height: 6)

                        Button {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                workspace.page = .liveScreen
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Text("LIVE SCREEN AWARENESS")
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 6, weight: .bold))
                            }
                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                            .foregroundStyle(
                                vision.liveScreenVisionEnabled
                                ? Color.green.opacity(0.95)
                                : Color.green.opacity(0.42)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Toggle(
                            "",
                            isOn: Binding(
                                get: { vision.liveScreenVisionEnabled },
                                set: { enabled in
                                    if enabled {
                                        vision.startLiveScreenVision()
                                    } else {
                                        vision.stopLiveScreenVision()
                                    }
                                }
                            )
                        )
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }
                    .padding(.horizontal, 10)
                }

                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        workspace.page = .textRecognition
                    }
                } label: {
                    VisionFeatureTile(
                        icon: "text.viewfinder",
                        title: "TEXT RECOGNITION",
                        subtitle: "Scan, edit and work with visible text",
                        status: "LOCAL",
                        statusKind: .local
                    )
                }
                .buttonStyle(.plain)
            }
            .frame(width: 330)

            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        workspace.page = .visualQA
                    }
                } label: {
                    VisionFeatureTile(
                        icon: "questionmark.bubble",
                        title: "VISUAL Q&A",
                        subtitle: "Ask questions about visual content",
                        status: "LOCAL",
                        statusKind: .local
                    )
                }
                .buttonStyle(.plain)

                VisionFeatureTile(
                    icon: "camera",
                    title: "CAMERA VISION",
                    subtitle: "Live camera analysis",
                    status: "PLANNED",
                    statusKind: .planned
                )

                VisionFeatureTile(
                    icon: "network",
                    title: "WEB VISION",
                    subtitle: "Online visual lookup and live data",
                    status: "NETWORK",
                    statusKind: .network
                )

                VisionAIResponseCard(
                    state:
                        vision.liveScreenVisionEnabled
                        ? (
                            vision.liveScreenIsThinking
                            ? .thinking
                            : (
                                vision.liveScreenError != nil
                                ? .error
                                : .result
                            )
                        )
                        : visionResponseState,
                    response:
                        vision.liveScreenVisionEnabled
                        ? (
                            vision.liveScreenError
                            ?? (
                                vision.liveScreenSummary.isEmpty
                                ? "Live screen awareness active."
                                : vision.liveScreenSummary
                            )
                        )
                        : visionResponse
                )

                VisionSystemCard()
            }
            .frame(width: 330)
        }
    }

    private var liveScreenPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        workspace.page = .overview
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("VISION")
                    }
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.78))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color.green.opacity(0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.16), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text("LIVE SCREEN")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.92))

                    Text("PASSIVE LOCAL AWARENESS // NO AUTOMATIC VOICE OUTPUT")
                        .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.34))
                }

                Spacer()

                Circle()
                    .fill(liveScreenStatusColor)
                    .frame(width: 5, height: 5)
                    .shadow(color: liveScreenStatusColor, radius: 4)

                Text(liveScreenStatusText)
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(liveScreenStatusColor.opacity(0.76))
            }

            HStack(spacing: 8) {
                liveScreenStartStopButton

                Button {
                    useLiveScreenInQA()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "questionmark.bubble")
                        Text("USE IN Q&A")
                    }
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.78))
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Color.green.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.13), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(
                    vision.liveScreenSummary
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .isEmpty
                )

                Spacer()

                HStack(spacing: 6) {
                    Image(systemName: "speaker.slash.fill")
                    Text("PASSIVE // SILENT")
                }
                .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.32))
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("CURRENT UNDERSTANDING")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.45))

                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            if vision.liveScreenIsThinking {
                                HStack(spacing: 7) {
                                    ProgressView()
                                        .controlSize(.small)

                                    Text("JARVIS IS INTERPRETING THE CURRENT SCREEN...")
                                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.yellow.opacity(0.64))
                                }
                            }

                            Text(
                                vision.liveScreenSummary.isEmpty
                                ? (
                                    vision.liveScreenVisionEnabled
                                    ? "Waiting for the first live screen observation..."
                                    : "Live Screen is paused. Press START to begin passive awareness."
                                )
                                : vision.liveScreenSummary
                            )
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(
                                vision.liveScreenSummary.isEmpty
                                ? Color.green.opacity(0.25)
                                : Color.green.opacity(0.88)
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                        }
                        .padding(12)
                    }
                    .frame(width: 456, height: 300)
                    .background(Color.black.opacity(0.68))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                vision.liveScreenIsThinking
                                ? Color.yellow.opacity(0.18)
                                : Color.green.opacity(0.13),
                                lineWidth: 1
                            )
                    )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("AWARENESS ENGINE")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.45))

                    VStack(alignment: .leading, spacing: 12) {
                        liveScreenInfoRow(
                            "MODE",
                            value:
                                vision.liveScreenVisionEnabled
                                ? "CONTINUOUS"
                                : "PAUSED"
                        )

                        liveScreenInfoRow(
                            "INTERVAL",
                            value: "~5 SEC"
                        )

                        liveScreenInfoRow(
                            "CAPTURE",
                            value: "UNDER HUD"
                        )

                        liveScreenInfoRow(
                            "REASONING",
                            value: "LOCAL + QWEN"
                        )

                        liveScreenInfoRow(
                            "AUTO TTS",
                            value: "OFF"
                        )

                        liveScreenInfoRow(
                            "AUTO MIC",
                            value: "OFF"
                        )

                        Rectangle()
                            .fill(Color.green.opacity(0.08))
                            .frame(height: 1)

                        Text(
                            "Live Screen only observes and updates text. It does not start the microphone and never calls TTS by itself. Voice responses remain controlled by the active JARVIS voice profile."
                        )
                        .font(.system(size: 6.5, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.28))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(width: 216, height: 300, alignment: .topLeading)
                    .background(Color.black.opacity(0.58))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.green.opacity(0.11), lineWidth: 1)
                    )
                }
            }

            if let error = vision.liveScreenError,
               !error.isEmpty {
                HStack(spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text(error)
                        .textSelection(.enabled)
                }
                .font(.system(size: 7, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.red.opacity(0.78))
                .padding(.horizontal, 10)
                .frame(width: 684, alignment: .leading)
                .frame(minHeight: 28)
                .background(Color.red.opacity(0.025))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.red.opacity(0.12), lineWidth: 1)
                )
            }

            HStack {
                Text("BACKGROUND VISION CONTEXT // LOCAL")
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.24))

                Spacer()

                Text(
                    vision.liveScreenVisionEnabled
                    ? "AWARENESS ACTIVE"
                    : "AWARENESS PAUSED"
                )
                .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(
                    vision.liveScreenVisionEnabled
                    ? Color.green.opacity(0.44)
                    : Color.green.opacity(0.24)
                )
            }

            Spacer()
        }
        .frame(width: 684)
    }

    private var liveScreenStartStopButton: some View {
        let isRunning = vision.liveScreenVisionEnabled
        let iconName = isRunning ? "stop.fill" : "play.fill"
        let title = isRunning ? "STOP" : "START"
        let foreground = isRunning
            ? Color.red.opacity(0.82)
            : Color.green.opacity(0.84)
        let background = isRunning
            ? Color.red.opacity(0.035)
            : Color.green.opacity(0.045)
        let border = isRunning
            ? Color.red.opacity(0.16)
            : Color.green.opacity(0.15)

        return Button {
            if isRunning {
                vision.stopLiveScreenVision()
            } else {
                vision.startLiveScreenVision()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: iconName)
                Text(title)
            }
            .font(.system(size: 7, weight: .bold, design: .monospaced))
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var liveScreenStatusText: String {
        if vision.liveScreenError != nil {
            return "ERROR"
        }

        if vision.liveScreenIsThinking {
            return "THINKING"
        }

        return vision.liveScreenVisionEnabled
            ? "WATCHING"
            : "PAUSED"
    }

    private var liveScreenStatusColor: Color {
        if vision.liveScreenError != nil {
            return .red
        }

        if vision.liveScreenIsThinking {
            return .yellow
        }

        return vision.liveScreenVisionEnabled
            ? .green
            : .gray
    }

    private func liveScreenInfoRow(
        _ title: String,
        value: String
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.30))

            Spacer()

            Text(value)
                .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.62))
        }
    }

    private func useLiveScreenInQA() {
        let summary =
            vision.liveScreenSummary
                .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !summary.isEmpty else {
            return
        }

        workspace.visualQASourceTitle =
            "LIVE SCREEN"

        workspace.visualQAContextSummary =
            summary

        workspace.visualQARecognizedText =
            vision.lastAnalysis?.recognizedText
            ?? ""

        workspace.visualQADetectedLabels =
            vision.lastAnalysis?.detectedLabels
            ?? []

        workspace.visualQAHistory.removeAll()
        workspace.visualQAQuestion = ""

        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            workspace.page = .visualQA
        }
    }


    private var visualQAPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        workspace.page = .overview
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("VISION")
                    }
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.78))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color.green.opacity(0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.16), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text("VISUAL Q&A")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.92))

                    Text(
                        workspace.visualQASourceTitle.isEmpty
                        ? "NO VISUAL CONTEXT"
                        : workspace.visualQASourceTitle
                    )
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.34))
                }

                Spacer()

                Circle()
                    .fill(
                        workspace.visualQAIsThinking
                        ? Color.yellow
                        : (
                            workspace.visualQAContextSummary.isEmpty
                            ? Color.gray.opacity(0.5)
                            : Color.green
                        )
                    )
                    .frame(width: 5, height: 5)
                    .shadow(
                        color:
                            workspace.visualQAIsThinking
                            ? Color.yellow
                            : Color.green,
                        radius: 4
                    )

                Text(
                    workspace.visualQAIsThinking
                    ? "THINKING"
                    : (
                        workspace.visualQAContextSummary.isEmpty
                        ? "WAITING"
                        : "CONTEXT READY"
                    )
                )
                .font(.system(size: 7, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.60))
            }

            HStack(spacing: 8) {
                qaActionButton("USE IMAGE", icon: "photo.badge.plus") {
                    chooseVisualQAImage()
                }

                qaActionButton("CAPTURE UNDER JARVIS", icon: "rectangle.on.rectangle") {
                    captureVisualQAScreen()
                }

                qaActionButton("CLEAR CHAT", icon: "trash") {
                    workspace.visualQAHistory.removeAll()
                    workspace.visualQAQuestion = ""
                }
                .disabled(workspace.visualQAHistory.isEmpty)
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("VISUAL CONTEXT")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.45))

                    ScrollView {
                        Text(
                            workspace.visualQAContextSummary.isEmpty
                            ? "Choose an image or capture what is underneath the JARVIS HUD."
                            : workspace.visualQAContextSummary
                        )
                        .font(.system(size: 7.5, design: .monospaced))
                        .foregroundStyle(
                            workspace.visualQAContextSummary.isEmpty
                            ? Color.green.opacity(0.22)
                            : Color.green.opacity(0.58)
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(10)
                    }
                    .frame(width: 220, height: 246)
                    .background(Color.black.opacity(0.58))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(Color.green.opacity(0.10), lineWidth: 1)
                    )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("CONVERSATION")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.45))

                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            if workspace.visualQAHistory.isEmpty {
                                Text("Ask JARVIS a question about the active visual context.")
                                    .font(.system(size: 8, design: .monospaced))
                                    .foregroundStyle(Color.green.opacity(0.22))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 4)
                            } else {
                                ForEach(workspace.visualQAHistory) { message in
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(
                                            message.role == .user
                                            ? "YOU"
                                            : "JARVIS"
                                        )
                                        .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(
                                            message.role == .user
                                            ? Color.green.opacity(0.42)
                                            : Color.green.opacity(0.68)
                                        )

                                        Text(message.text)
                                            .font(.system(size: 8, design: .monospaced))
                                            .foregroundStyle(
                                                message.role == .user
                                                ? Color.green.opacity(0.64)
                                                : Color.green.opacity(0.86)
                                            )
                                            .textSelection(.enabled)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(
                                        Color.green.opacity(
                                            message.role == .user
                                            ? 0.020
                                            : 0.035
                                        )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(
                                                Color.green.opacity(
                                                    message.role == .user
                                                    ? 0.07
                                                    : 0.11
                                                ),
                                                lineWidth: 1
                                            )
                                    )
                                }

                                if workspace.visualQAIsThinking {
                                    HStack(spacing: 6) {
                                        ProgressView()
                                            .controlSize(.small)

                                        Text("JARVIS IS THINKING...")
                                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                                            .foregroundStyle(Color.green.opacity(0.42))
                                    }
                                    .padding(.vertical, 5)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                    }
                    .frame(width: 448, height: 246)
                    .background(Color.black.opacity(0.62))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(Color.green.opacity(0.12), lineWidth: 1)
                    )
                }
            }

            HStack(spacing: 8) {
                ZStack(alignment: .topLeading) {
                    TextEditor(
                        text: $workspace.visualQAQuestion
                    )
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.88))
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.62))

                    if workspace.visualQAQuestion.isEmpty {
                        Text("Ask JARVIS about this image or screen...")
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(Color.green.opacity(0.24))
                            .padding(.leading, 10)
                            .padding(.top, 8)
                            .allowsHitTesting(false)
                    }
                }
                .frame(height: 42)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.green.opacity(0.14), lineWidth: 1)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 6)
                )

                Button {
                    askVisualQA()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.circle.fill")
                        Text("ASK")
                    }
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.84))
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(Color.green.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.15), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(
                    workspace.visualQAContextSummary.isEmpty
                    || workspace.visualQAQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || workspace.visualQAIsThinking
                )
            }

            HStack {
                Text("APPLE VISION CONTEXT // LOCAL")
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.24))

                Spacer()

                Text("\(workspace.visualQAHistory.count) MESSAGES")
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.30))
            }

            Spacer()
        }
        .frame(width: 684)
    }

    private var textRecognitionPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                        workspace.page = .overview
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("VISION")
                    }
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.78))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color.green.opacity(0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.16), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text("TEXT RECOGNITION")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.92))
                    Text("LOCAL OCR WORKSPACE")
                        .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.34))
                }

                Spacer()

                Circle()
                    .fill(workspace.ocrStatus == "READY" ? Color.green : Color.yellow)
                    .frame(width: 5, height: 5)
                    .shadow(
                        color: workspace.ocrStatus == "READY" ? Color.green : Color.yellow,
                        radius: 4
                    )

                Text(workspace.ocrStatus)
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.60))
            }

            HStack(spacing: 8) {
                ocrActionButton("SCAN IMAGE", icon: "photo.badge.plus") {
                    scanTextImage()
                }

                ocrActionButton("COPY ALL", icon: "doc.on.doc") {
                    copyOCRText()
                }
                .disabled(workspace.ocrText.isEmpty)

                ocrActionButton("UNDO", icon: "arrow.uturn.backward") {
                    undoOCRText()
                }
                .disabled(workspace.previousOCRText == nil)

                ocrActionButton("CLEAR", icon: "trash") {
                    guard !workspace.ocrText.isEmpty else { return }
                    workspace.previousOCRText = workspace.ocrText
                    workspace.ocrText = ""
                    workspace.ocrStatus = "READY"
                }
                .disabled(workspace.ocrText.isEmpty)
            }

            ZStack(alignment: .topLeading) {
                TextEditor(text: $workspace.ocrText)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.90))
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(Color.black.opacity(0.72))

                if workspace.ocrText.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("NO TEXT LOADED")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.green.opacity(0.32))
                        Text("SCAN IMAGE to extract the complete visible text. The result is editable.")
                            .font(.system(size: 7, design: .monospaced))
                            .foregroundStyle(Color.green.opacity(0.20))
                    }
                    .padding(18)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: 684, height: 250)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.green.opacity(0.16), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))

            HStack(spacing: 8) {
                ocrAIButton("ANALYZE", icon: "sparkles") {
                    runOCRAI(.analyze)
                }
                ocrAIButton("CLEAN FORMAT", icon: "text.alignleft") {
                    runOCRAI(.clean)
                }
                ocrAIButton("REWRITE", icon: "pencil.line") {
                    runOCRAI(.rewrite)
                }
                ocrAIButton("EXPAND", icon: "arrow.up.left.and.arrow.down.right") {
                    runOCRAI(.expand)
                }
                ocrAIButton("SUMMARIZE", icon: "text.badge.minus") {
                    runOCRAI(.summarize)
                }
                ocrAIButton("SOLVE", icon: "checkmark.circle") {
                    runOCRAI(.solve)
                }
            }
            .disabled(workspace.ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || workspace.ocrStatus == "THINKING")

            HStack(spacing: 8) {
                TextField(
                    "Tell JARVIS what to do with this text...",
                    text: $workspace.ocrCustomCommand
                )
                .textFieldStyle(.plain)
                .font(.system(size: 8, design: .monospaced))
                .foregroundStyle(Color.green.opacity(0.88))
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Color.black.opacity(0.62))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.green.opacity(0.14), lineWidth: 1)
                )
                .onSubmit {
                    runOCRCustomCommand()
                }

                Button {
                    runOCRCustomCommand()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.circle.fill")
                        Text("SEND")
                    }
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.82))
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(Color.green.opacity(0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.green.opacity(0.14), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(
                    workspace.ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || workspace.ocrCustomCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || workspace.ocrStatus == "THINKING"
                )
            }

            if !workspace.ocrAIResult.isEmpty {
                ScrollView {
                    Text(workspace.ocrAIResult)
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundStyle(Color.green.opacity(0.72))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(10)
                }
                .frame(width: 684)
                .frame(maxHeight: 70)
                .background(Color.black.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.green.opacity(0.10), lineWidth: 1)
                )
            }

            HStack {
                Text("AI TEXT OPERATIONS // QWEN")
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.24))
                Spacer()
                Text("\(workspace.ocrText.count) CHARACTERS")
                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.green.opacity(0.30))
            }

            Spacer()
        }
        .frame(width: 684)
    }

    private func ocrActionButton(
        _ title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 7, weight: .bold, design: .monospaced))
            .foregroundStyle(Color.green.opacity(0.82))
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(Color.green.opacity(0.045))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.green.opacity(0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private enum OCRAIOperation {
        case analyze
        case clean
        case rewrite
        case expand
        case summarize
        case solve
    }

    private func ocrAIButton(
        _ title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 6.5, weight: .bold, design: .monospaced))
            .foregroundStyle(Color.green.opacity(0.74))
            .padding(.horizontal, 8)
            .frame(height: 25)
            .background(Color.green.opacity(0.035))
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.green.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func runOCRAI(_ operation: OCRAIOperation) {
        let source = workspace.ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty else { return }

        let instruction: String
        let modifiesDocument: Bool

        switch operation {
        case .analyze:
            instruction = """
            Analyze the following text. Explain what it is, its main points, important details, and anything that may require attention.
            LANGUAGE RULE: Respond in English by default. Do not switch languages merely because visible screen text is Polish. Only use Polish or another language when the user explicitly asks you to respond in that language. Be concise but useful.
            Do not rewrite the source text.
            """
            modifiesDocument = false

        case .clean:
            instruction = """
            Clean the formatting of the following OCR text.
            Fix broken line wrapping, accidental repeated whitespace and obvious OCR formatting artifacts.
            Preserve the original meaning, wording, paragraphs, lists and language.
            Do not summarize, explain, add information, or translate.
            Return ONLY the cleaned text.
            """
            modifiesDocument = true

        case .rewrite:
            instruction = """
            Rewrite the following text so it is clearer, more natural and easier to read while preserving its meaning and language.
            Do not add unsupported facts.
            Return ONLY the rewritten text.
            """
            modifiesDocument = true

        case .expand:
            instruction = """
            Expand the following text with clearer explanations and useful detail while staying faithful to its subject.
            Preserve the language of the source.
            Return ONLY the expanded text.
            """
            modifiesDocument = true

        case .summarize:
            instruction = """
            Summarize the following text clearly and concisely.
            Preserve the language of the source.
            Return ONLY the summary.
            """
            modifiesDocument = true

        case .solve:
            instruction = """
            Solve the task or problem contained in the following OCR text.
            If it is a school exercise, show the reasoning clearly and give the final answer.
            If the text contains multiple tasks, solve them in order.
            Answer in the language of the source unless the user text clearly indicates otherwise.
            Do not invent missing information; point out what is missing when necessary.
            """
            modifiesDocument = false
        }

        workspace.ocrStatus = "THINKING"
        workspace.ocrAIResult = ""

        Task {
            do {
                let answer = try await AIManager.shared.ask(
                    """
                    You are JARVIS working inside the active Vision Text Recognition workspace.

                    \(instruction)

                    ACTIVE DOCUMENT:
                    \(source)
                    """
                )
                .trimmingCharacters(in: .whitespacesAndNewlines)

                if modifiesDocument {
                    workspace.previousOCRText = workspace.ocrText
                    workspace.ocrText = answer
                    workspace.ocrAIResult = ""
                } else {
                    workspace.ocrAIResult = answer
                }

                workspace.ocrStatus = "READY"
            } catch {
                print("JARVIS OCR AI ERROR:", error.localizedDescription)
                workspace.ocrAIResult = "AI operation unavailable."
                workspace.ocrStatus = "AI ERROR"
            }
        }
    }

    private func runOCRCustomCommand() {
        let source = workspace.ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        let command = workspace.ocrCustomCommand.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !source.isEmpty, !command.isEmpty else { return }

        workspace.ocrStatus = "THINKING"
        workspace.ocrAIResult = ""

        Task {
            do {
                let answer = try await AIManager.shared.ask(
                    """
                    You are JARVIS working inside the active Vision Text Recognition workspace.

                    The user gave you a direct instruction for the ACTIVE DOCUMENT.

                    USER INSTRUCTION:
                    \(command)

                    ACTIVE DOCUMENT:
                    \(source)

                    Follow the instruction exactly.
                    If the user asks to change/rewrite/clean/translate/transform the document, return ONLY the transformed document.
                    If the user asks a question, asks for an explanation, analysis, solution, or answer, return the answer without altering the document.
                    """
                )
                .trimmingCharacters(in: .whitespacesAndNewlines)

                let mutatingKeywords = [
                    "rewrite", "rephrase", "clean", "format", "translate",
                    "zmień", "przepisz", "przeredaguj", "wyczyść", "sformatuj",
                    "przetłumacz", "skróć tekst", "rozwiń tekst"
                ]

                let lowered = command.lowercased()
                let shouldReplaceDocument = mutatingKeywords.contains {
                    lowered.contains($0)
                }

                if shouldReplaceDocument {
                    workspace.previousOCRText = workspace.ocrText
                    workspace.ocrText = answer
                    workspace.ocrAIResult = ""
                } else {
                    workspace.ocrAIResult = answer
                }

                workspace.ocrStatus = "READY"
                workspace.ocrCustomCommand = ""
            } catch {
                print("JARVIS OCR CUSTOM COMMAND ERROR:", error.localizedDescription)
                workspace.ocrAIResult = "AI operation unavailable."
                workspace.ocrStatus = "AI ERROR"
            }
        }
    }

    private func qaActionButton(
        _ title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 7, weight: .bold, design: .monospaced))
            .foregroundStyle(Color.green.opacity(0.80))
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(Color.green.opacity(0.045))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.green.opacity(0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func chooseVisualQAImage() {
        let panel = NSOpenPanel()
        panel.title = "JARVIS VISUAL Q&A — SELECT IMAGE"
        panel.prompt = "USE IMAGE"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        workspace.visualQAIsThinking = true
        workspace.visualQASourceTitle = "IMAGE // \(url.lastPathComponent.uppercased())"

        Task {
            await vision.analyzeImage(at: url)

            guard let analysis = vision.lastAnalysis else {
                workspace.visualQAIsThinking = false
                workspace.visualQASourceTitle = "IMAGE ANALYSIS ERROR"
                return
            }

            workspace.selectedImageURL = url
            workspace.visualQAContextSummary = analysis.summary
            workspace.visualQAHistory.removeAll()
            workspace.visualQAIsThinking = false
        }
    }

    private func captureVisualQAScreen() {
        workspace.visualQAIsThinking = true
        workspace.visualQASourceTitle = "CURRENT SCREEN"

        Task {
            await vision.analyzeCurrentScreen()

            guard let analysis = vision.lastAnalysis else {
                workspace.visualQAIsThinking = false
                workspace.visualQASourceTitle = vision.status
                return
            }

            workspace.visualQAContextSummary = analysis.summary
            workspace.visualQAHistory.removeAll()
            workspace.visualQAIsThinking = false
        }
    }

    private func askVisualQA() {
        let question = workspace.visualQAQuestion
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let context = workspace.visualQAContextSummary
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let recognizedText = workspace.visualQARecognizedText
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let detectedElements = workspace.visualQADetectedLabels
            .joined(separator: ", ")

        guard !question.isEmpty,
              !context.isEmpty,
              !workspace.visualQAIsThinking else {
            return
        }

        workspace.visualQAHistory.append(
            VisionQAMessage(
                role: .user,
                text: question
            )
        )

        workspace.visualQAQuestion = ""
        workspace.visualQAIsThinking = true

        let recentConversation =
            workspace.visualQAHistory
                .suffix(8)
                .map { message in
                    let speaker =
                        message.role == .user
                        ? "USER"
                        : "JARVIS"

                    return "\(speaker): \(message.text)"
                }
                .joined(separator: "\n")

        Task {
            do {
                let answer = try await AIManager.shared.ask(
                    """
                    You are JARVIS Vision in VISUAL Q&A mode.

                    Answer the user's question using ONLY information supported by the ACTIVE VISUAL CONTEXT below and the conversation.
                    FULL RECOGNIZED TEXT is the authoritative source for exact visible wording, numbers, equations, names, document content and school tasks.
                    Use the visual summary and detected elements for broader visual questions.
                    Do not pretend that you can inspect pixels beyond the supplied context.
                    Never mention OCR, classifiers, confidence scores, extraction pipelines, or technical implementation unless the user asks.
                    If the supplied context does not contain enough information, say clearly that you cannot determine it from the current visual context.
                    LANGUAGE RULE: Respond in English by default. Do not switch languages merely because the visual content or conversation contains Polish. Only use Polish or another language when the user explicitly requests that response language in the current question.

                    VISUAL SUMMARY:
                    \(context)

                    FULL RECOGNIZED TEXT:
                    \(recognizedText.isEmpty ? "[no readable text detected]" : recognizedText)

                    DETECTED VISUAL ELEMENTS:
                    \(detectedElements.isEmpty ? "[none]" : detectedElements)

                    RECENT VISUAL Q&A:
                    \(recentConversation)

                    CURRENT QUESTION:
                    \(question)
                    """
                )
                .trimmingCharacters(in: .whitespacesAndNewlines)

                workspace.visualQAHistory.append(
                    VisionQAMessage(
                        role: .jarvis,
                        text: answer
                    )
                )

                workspace.visualQAIsThinking = false
            } catch {
                print(
                    "JARVIS VISUAL Q&A ERROR:",
                    error.localizedDescription
                )

                workspace.visualQAHistory.append(
                    VisionQAMessage(
                        role: .jarvis,
                        text: "Visual Q&A is currently unavailable."
                    )
                )

                workspace.visualQAIsThinking = false
            }
        }
    }

    private func scanTextImage() {
        let panel = NSOpenPanel()
        panel.title = "JARVIS OCR — SELECT IMAGE"
        panel.prompt = "SCAN"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        workspace.previousOCRText = workspace.ocrText.isEmpty ? nil : workspace.ocrText
        workspace.ocrStatus = "SCANNING"

        Task {
            await vision.analyzeImage(at: url)

            guard let analysis = vision.lastAnalysis else {
                workspace.ocrStatus = "OCR ERROR"
                return
            }

            workspace.ocrText = analysis.recognizedText
            workspace.ocrStatus = workspace.ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "NO TEXT"
                : "READY"
        }
    }

    private func copyOCRText() {
        guard !workspace.ocrText.isEmpty else { return }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(
            workspace.ocrText,
            forType: .string
        )

        workspace.ocrStatus = "COPIED"

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if workspace.ocrStatus == "COPIED" {
                workspace.ocrStatus = "READY"
            }
        }
    }

    private func undoOCRText() {
        guard let previous = workspace.previousOCRText else {
            return
        }

        let current = workspace.ocrText
        workspace.ocrText = previous
        workspace.previousOCRText = current
        workspace.ocrStatus = "READY"
    }

    private func chooseImage() {
        let panel = NSOpenPanel()
        panel.title = "JARVIS VISION — SELECT IMAGE"
        panel.prompt = "ANALYZE"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        workspace.selectedImageURL = url
        visionResponse = ""
        visionResponseState = .analyzing

        Task {
            await vision.analyzeImage(at: url)

            guard let analysis = vision.lastAnalysis else {
                visionResponse = "I couldn't understand this image."
                visionResponseState = .error
                return
            }

            visionResponseState = .thinking

            let prompt = """
            You are JARVIS Vision.

            Based ONLY on the visual information extracted below, describe what is visible in the image in a natural, useful way.

            Do not dump OCR text.
            Do not list confidence percentages.
            Do not mention labels, OCR, classifiers, or technical analysis.
            Do not say "the extracted data says".
            Summarize the important visible content in 2-4 short sentences.
            LANGUAGE RULE: Respond in English by default. Do not switch languages merely because visible screen text is Polish. Only use Polish or another language when the user explicitly asks you to respond in that language.
            If the image appears to be a user interface, explain what interface or screen is visible and what the important sections show.
            Never claim to see details that are not supported by the supplied information.

            VISUAL SUMMARY:
            \(analysis.summary)

            FULL RECOGNIZED SCREEN TEXT:
            \(analysis.recognizedText.isEmpty ? "[no readable text detected]" : analysis.recognizedText)

            DETECTED VISUAL ELEMENTS:
            \(analysis.detectedLabels.isEmpty ? "[none]" : analysis.detectedLabels.joined(separator: ", "))
            """

            do {
                let answer = try await AIManager.shared.ask(prompt)

                visionResponse = answer.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                visionResponseState = .result

            } catch {
                print(
                    "JARVIS VISION AI ERROR:",
                    error.localizedDescription
                )

                visionResponse = "Vision reasoning unavailable."
                visionResponseState = .error
            }
        }
    }

    private func analyzeScreen() {
        visionResponse = ""
        visionResponseState = .analyzing

        Task {
            await vision.analyzeCurrentScreen()

            guard let analysis = vision.lastAnalysis else {
                visionResponse =
                    vision.status == "SCREEN ACCESS REQUIRED"
                    ? "Screen access is required. Enable Screen Recording for Terminal in System Settings."
                    : "I couldn't analyze the screen."

                visionResponseState = .error
                return
            }

            visionResponseState = .thinking

            let prompt = """
            You are JARVIS Vision.

            Analyze the user's current Mac screen as an intelligent visual assistant, not as a text scanner.

            Build a coherent understanding of what the user is doing. Identify the likely application or workspace, the main visible content, important UI sections, readable text, numbers, warnings, statuses, files, controls, and anything that appears relevant to the user's current task.

            Interpret relationships between the visible elements. Explain what the screen appears to be for, what is happening, and what information is important. If something looks actionable or unusual, mention it. Do not merely repeat extracted text or produce a disconnected list.

            Be detailed enough that the user could understand the important state of the screen without looking at it, while never inventing details that are not supported by the supplied visual information.

            IMPORTANT IDENTITY CONTEXT:
            If the visible interface contains JARVIS branding such as "JARVIS", "JARVIS CORE", "VISION", "VOICE", "CHAT", "SYSTEM", or the green tactical HUD, understand that this is YOUR OWN JARVIS interface. You may naturally say "mój interfejs", "mój panel" or "mój HUD" instead of describing JARVIS as a separate app.

            Do not dump OCR text.
            Do not list confidence percentages.
            Do not mention labels, OCR, classifiers, screenshots, or technical analysis.
            Focus on the active interface, important visible content, warnings, controls, and useful context.
            Summarize in 2-4 short sentences.
            LANGUAGE RULE: Respond in English by default. Do not switch languages merely because visible screen text is Polish. Only use Polish or another language when the user explicitly asks you to respond in that language.
            Never claim to see details that are not supported by the supplied information.

            VISUAL SUMMARY:
            \(analysis.summary)

            FULL RECOGNIZED SCREEN TEXT:
            \(analysis.recognizedText.isEmpty ? "[no readable text detected]" : analysis.recognizedText)

            DETECTED VISUAL ELEMENTS:
            \(analysis.detectedLabels.isEmpty ? "[none]" : analysis.detectedLabels.joined(separator: ", "))
            """

            do {
                let answer = try await AIManager.shared.ask(prompt)

                visionResponse = answer.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                visionResponseState = .result

            } catch {
                print(
                    "JARVIS SCREEN VISION AI ERROR:",
                    error.localizedDescription
                )

                visionResponse = "Vision reasoning unavailable."
                visionResponseState = .error
            }
        }
    }
}


private enum VisionTileStatusKind {
    case local
    case network
    case planned
}


private struct VisionFeatureTile:
    View {

    let icon:
        String

    let title:
        String

    let subtitle:
        String

    let status:
        String

    let statusKind:
        VisionTileStatusKind

    @ObservedObject private var network =
        NetworkMonitor.shared

    @State private var hover =
        false

    var body: some View {

        HStack(
            spacing: 12
        ) {

            ZStack {

                RoundedRectangle(
                    cornerRadius: 7
                )
                .fill(
                    Color.green.opacity(
                        hover
                        ? 0.055
                        : 0.045
                    )
                )

                Image(
                    systemName: icon
                )
                .font(
                    .system(
                        size: 17,
                        weight: .light
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.82)
                )
            }
            .frame(
                width: 44,
                height: 44
            )

            VStack(
                alignment: .leading,
                spacing: 4
            ) {

                Text(title)
                    .font(
                        .system(
                            size: 9,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(
                            hover ? 1.0 : 0.86
                        )
                    )

                Text(subtitle)
                    .font(
                        .system(
                            size: 6.5,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(
                            hover ? 0.62 : 0.30
                        )
                    )
                    .lineLimit(2)
            }

            Spacer()

            VStack(
                alignment: .trailing,
                spacing: 5
            ) {

                Circle()
                    .fill(statusColor)
                    .frame(
                        width: 5,
                        height: 5
                    )
                    .shadow(
                        color: statusShadow,
                        radius: 4
                    )

                Text(displayedStatus)
                    .font(
                        .system(
                            size: 6,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        statusColor.opacity(0.88)
                    )
            }
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            minHeight: 84
        )
        .background(
            Color.black.opacity(
                hover ? 0.82 : 0.52
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 7
            )
            .stroke(
                Color.green.opacity(
                    hover
                    ? 0.34
                    : 0.10
                ),
                lineWidth: 1
            )
        )
        .shadow(
            color: hover
                ? Color.green.opacity(0.10)
                : Color.clear,
            radius: 8
        )
        .onHover { value in

            withAnimation(
                .easeInOut(
                    duration: 0.16
                )
            ) {
                hover = value
            }
        }
    }

    private var displayedStatus:
        String {

        if statusKind == .network {
            return network.isOnline
                ? status
                : "UNAVAILABLE"
        }

        return status
    }

    private var statusColor:
        Color {

        switch statusKind {

        case .local:
            return .green

        case .network:
            return network.isOnline
                ? .yellow
                : .red

        case .planned:
            return .gray
        }
    }

    private var statusShadow:
        Color {

        switch statusKind {

        case .local:
            return .green

        case .network:
            return network.isOnline
                ? .yellow
                : .red

        case .planned:
            return .clear
        }
    }
}


private enum VisionResponseState {
    case idle
    case analyzing
    case thinking
    case result
    case error
}


private struct VisionAIResponseCard:
    View {

    let state:
        VisionResponseState

    let response:
        String

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 9
        ) {

            HStack(
                spacing: 7
            ) {

                Circle()
                    .fill(statusColor)
                    .frame(
                        width: 6,
                        height: 6
                    )
                    .shadow(
                        color: statusColor,
                        radius:
                            state == .idle
                            ? 0
                            : 5
                    )

                Text(statusText)
                    .font(
                        .system(
                            size: 8,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        statusColor.opacity(0.9)
                    )

                Spacer()
            }

            Group {

                switch state {

                case .idle:

                    Text(
                        "SELECT IMAGE ANALYSIS"
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.28)
                    )

                case .analyzing:

                    HStack(
                        spacing: 7
                    ) {

                        ProgressView()
                            .controlSize(.small)

                        Text(
                            "Scanning image..."
                        )
                    }
                    .foregroundStyle(
                        Color.green.opacity(0.72)
                    )

                case .thinking:

                    HStack(
                        spacing: 7
                    ) {

                        ProgressView()
                            .controlSize(.small)

                        Text(
                            "JARVIS is interpreting the scene..."
                        )
                    }
                    .foregroundStyle(
                        Color.yellow.opacity(0.82)
                    )

                case .result:

                    ScrollView {

                        Text(response)
                            .foregroundStyle(
                                Color.green.opacity(0.94)
                            )
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                            .textSelection(
                                .enabled
                            )
                    }

                case .error:

                    Text(response)
                        .foregroundStyle(
                            Color.red.opacity(0.88)
                        )
                }
            }
            .font(
                .system(
                    size: 9,
                    weight: .medium,
                    design: .monospaced
                )
            )
        }
        .padding(
            .horizontal,
            14
        )
        .padding(
            .vertical,
            12
        )
        .frame(
            maxWidth: .infinity,
            minHeight: 110,
            maxHeight: 145,
            alignment: .topLeading
        )
        .background(
            Color.black.opacity(0.94)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 9
            )
            .stroke(
                statusColor.opacity(
                    state == .idle
                    ? 0.16
                    : 0.55
                ),
                lineWidth: 1
            )
        )
        .shadow(
            color:
                state == .idle
                ? Color.clear
                : statusColor.opacity(0.18),
            radius: 10
        )
        .animation(
            .easeInOut(
                duration: 0.18
            ),
            value: state
        )
    }

    private var statusText:
        String {

        switch state {
        case .idle:
            return "VISION"
        case .analyzing:
            return "ANALYZING"
        case .thinking:
            return "PROCESSING"
        case .result:
            return "JARVIS"
        case .error:
            return "ERROR"
        }
    }

    private var statusColor:
        Color {

        switch state {
        case .idle:
            return .green
        case .analyzing:
            return .green
        case .thinking:
            return .yellow
        case .result:
            return .green
        case .error:
            return .red
        }
    }
}


private struct VisionSystemCard:
    View {

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 8
        ) {

            Text("VISION ENGINE")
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

            HStack {

                Text("LOCAL FIRST")
                    .font(
                        .system(
                            size: 10,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.84)
                    )

                Spacer()

                Circle()
                    .fill(Color.green)
                    .frame(
                        width: 5,
                        height: 5
                    )
                    .shadow(
                        color: .green,
                        radius: 5
                    )

                Text("READY")
                    .font(
                        .system(
                            size: 6.5,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.66)
                    )
            }

            Text(
                "Offline-capable features stay available without network access."
            )
            .font(
                .system(
                    size: 6.5,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.28)
            )
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color.black.opacity(0.52)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 7
            )
            .stroke(
                Color.green.opacity(0.10),
                lineWidth: 1
            )
        )
    }
}
