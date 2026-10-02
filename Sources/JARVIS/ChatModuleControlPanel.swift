import SwiftUI
import AppKit

private enum JarvisChatStatus: String {
    case idle = "IDLE"
    case readingVision = "READING VISION"
    case readingScreen = "READING SCREEN"
    case readingDocument = "READING DOCUMENT"
    case thinking = "THINKING"
    case generating = "GENERATING"
    case creatingFile = "CREATING FILE"
    case saving = "SAVING"
    case stopped = "STOPPED"
    case error = "ERROR"
}

struct ChatModuleControlPanel: View {

    @ObservedObject private var chat =
        ChatWorkspaceState.shared

    @ObservedObject private var visionState =
        VisionWorkspaceState.shared

    @ObservedObject private var vision =
        VisionManager.shared

    @State private var input = ""
    @State private var status: JarvisChatStatus = .idle
    @State private var generationTask: Task<Void, Never>?
    @State private var editingMessageID: UUID?
    @State private var showContextDetails = false
    @State private var artifactError = ""
    @State private var contextActionStatus = ""
    @State private var showHistory = false
    @State private var historySearch = ""

    private var isBusy: Bool {
        generationTask != nil
    }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            header

            if showHistory {
                historyPanel
            }

            modeBar
            contextBar

            if showContextDetails {
                contextDetails
            }

            conversation
            composer
            artifactShelf
            footer
        }
        .padding(.top, 24)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("CHAT")
                    .font(
                        .system(
                            size: 11,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.92)
                    )

                Text(
                    "AI TERMINAL // WORKSPACE CORE"
                )
                .font(
                    .system(
                        size: 6.5,
                        weight: .semibold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.34)
                )
            }

            Spacer()

            Button {
                withAnimation(
                    .easeInOut(
                        duration: 0.18
                    )
                ) {
                    showHistory.toggle()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(
                        systemName:
                            "clock.arrow.circlepath"
                    )

                    Text("HISTORY")
                }
                .font(
                    .system(
                        size: 6.3,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    showHistory
                    ? Color.yellow.opacity(0.68)
                    : Color.green.opacity(0.42)
                )
            }
            .buttonStyle(.plain)

            statusView

            Button("NEW CHAT") {
                stopGeneration()
                chat.newChat()
                input = ""
                editingMessageID = nil
                status = .idle
            }
            .buttonStyle(.plain)
            .font(
                .system(
                    size: 6.5,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.60)
            )
        }
    }

    private var statusView: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 5, height: 5)
                .shadow(
                    color: statusColor,
                    radius: isBusy ? 5 : 2
                )

            if isBusy {
                ProgressView()
                    .controlSize(.mini)
            }

            Text(status.rawValue)
                .font(
                    .system(
                        size: 6.3,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    statusColor.opacity(0.82)
                )
        }
    }

    private var historyPanel: some View {
        VStack(
            alignment: .leading,
            spacing: 7
        ) {
            HStack(spacing: 7) {
                Image(
                    systemName:
                        "magnifyingglass"
                )
                .font(
                    .system(
                        size: 7,
                        weight: .semibold
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.32)
                )

                TextField(
                    "Search conversations",
                    text:
                        $historySearch
                )
                .textFieldStyle(.plain)
                .font(
                    .system(
                        size: 7,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.72)
                )

                Spacer()

                Text(
                    "\(chat.conversations.count) CHATS"
                )
                .font(
                    .system(
                        size: 5.8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.24)
                )
            }
            .padding(
                .horizontal,
                8
            )
            .frame(
                height: 25
            )
            .background(
                Color.black.opacity(0.42)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 5
                )
                .stroke(
                    Color.green.opacity(0.08),
                    lineWidth: 1
                )
            )

            ScrollView(
                .horizontal,
                showsIndicators: false
            ) {
                HStack(spacing: 6) {
                    ForEach(
                        filteredConversations
                    ) { conversation in
                        historyCard(
                            conversation
                        )
                    }
                }
            }
            .frame(
                height: 42
            )
        }
        .padding(8)
        .background(
            LinearGradient(
                colors: [
                    Color.green.opacity(0.018),
                    Color.black.opacity(0.48)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 7
            )
            .stroke(
                Color.green.opacity(0.09),
                lineWidth: 1
            )
        )
    }

    private var filteredConversations:
        [JarvisChatConversation] {

        let query =
            historySearch
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .lowercased()

        if query.isEmpty {
            return chat
                .conversations
                .sorted {
                    $0.updatedAt
                    > $1.updatedAt
                }
        }

        return chat
            .conversations
            .filter {
                $0.title
                    .lowercased()
                    .contains(
                        query
                    )
                || $0.messages
                    .contains {
                        $0.text
                            .lowercased()
                            .contains(
                                query
                            )
                    }
            }
            .sorted {
                $0.updatedAt
                > $1.updatedAt
            }
    }

    private func historyCard(
        _ conversation:
            JarvisChatConversation
    ) -> some View {

        let selected =
            chat.activeConversationID
            == conversation.id

        return HStack(spacing: 6) {
            Button {
                stopGeneration(
                    silent: true
                )

                chat.selectConversation(
                    conversation.id
                )
            } label: {
                VStack(
                    alignment: .leading,
                    spacing: 2
                ) {
                    Text(
                        conversation.title
                    )
                    .font(
                        .system(
                            size: 6.1,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        selected
                        ? Color.green.opacity(0.78)
                        : Color.green.opacity(0.38)
                    )
                    .lineLimit(1)

                    Text(
                        "\(conversation.messages.count) MSG // \(historyTime(conversation.updatedAt))"
                    )
                    .font(
                        .system(
                            size: 5.3,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.18)
                    )
                }
                .frame(
                    width: 128,
                    alignment: .leading
                )
            }
            .buttonStyle(.plain)

            Button {
                chat.deleteConversation(
                    conversation.id
                )
            } label: {
                Image(
                    systemName:
                        "xmark"
                )
                .font(
                    .system(
                        size: 6.5,
                        weight: .bold
                    )
                )
                .foregroundStyle(
                    Color.red.opacity(0.38)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(
            .horizontal,
            8
        )
        .frame(
            height: 34
        )
        .background(
            Color.green.opacity(
                selected ? 0.050 : 0.014
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                Color.green.opacity(
                    selected ? 0.18 : 0.06
                ),
                lineWidth: 1
            )
        )
    }

    private var modeBar: some View {
        HStack(spacing: 5) {
            ForEach(
                JarvisChatMode.allCases
            ) { mode in
                modeButton(mode)
            }

            Spacer()

            Text(
                "\(chat.messages.count) MSG"
            )
            .font(
                .system(
                    size: 6,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.25)
            )
        }
    }

    private func modeButton(
        _ mode: JarvisChatMode
    ) -> some View {
        let selected =
            chat.mode == mode

        return Button(
            mode.rawValue
        ) {
            chat.mode = mode
        }
        .buttonStyle(.plain)
        .font(
            .system(
                size: 6.5,
                weight: .bold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            selected
            ? Color.green.opacity(0.92)
            : Color.green.opacity(0.34)
        )
        .padding(
            .horizontal,
            8
        )
        .frame(
            height: 22
        )
        .background(
            Color.green.opacity(
                selected ? 0.075 : 0.018
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 5
            )
            .stroke(
                Color.green.opacity(
                    selected ? 0.22 : 0.07
                ),
                lineWidth: 1
            )
        )
    }

    private var contextBar: some View {
        HStack(spacing: 8) {
            Text("CONTEXT")
                .font(
                    .system(
                        size: 5.8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.25)
                )

            contextChip(
                title: "AI",
                icon: "brain",
                active: true,
                available: true
            ) {}

            visionContextControl
            screenContextControl
            documentContextControl

            Spacer()

            if !contextActionStatus.isEmpty {
                Text(contextActionStatus)
                    .font(
                        .system(
                            size: 5.6,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.yellow.opacity(0.52)
                    )
                    .lineLimit(1)
            }

            Button {
                withAnimation(
                    .easeInOut(duration: 0.18)
                ) {
                    showContextDetails.toggle()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(
                        systemName:
                            showContextDetails
                            ? "chevron.up"
                            : "chevron.down"
                    )

                    Text(
                        showContextDetails
                        ? "LESS"
                        : "DETAILS"
                    )
                }
                .font(
                    .system(
                        size: 5.8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.38)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(
            LinearGradient(
                colors: [
                    Color.green.opacity(0.025),
                    Color.black.opacity(0.32)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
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

    private var visionContextControl: some View {
        HStack(spacing: 3) {
            contextChip(
                title: "VISION",
                icon: "eye",
                active:
                    chat.useVisionContext,
                available:
                    visionContextAvailable
            ) {
                if visionContextAvailable {
                    chat.useVisionContext.toggle()

                    contextActionStatus =
                        chat.useVisionContext
                        ? "VISION LINKED"
                        : "VISION MUTED"
                } else {
                    attachVisionImage()
                }
            }

            tacticalIconButton(
                icon: "plus",
                help:
                    "Attach image"
            ) {
                attachVisionImage()
            }
        }
    }

    private var screenContextControl: some View {
        HStack(spacing: 3) {
            contextChip(
                title:
                    vision.liveScreenVisionEnabled
                    ? "SCREEN LIVE"
                    : "SCREEN",
                icon:
                    vision.liveScreenVisionEnabled
                    ? "dot.radiowaves.left.and.right"
                    : "display",
                active:
                    chat.useScreenContext,
                available:
                    screenContextAvailable
            ) {
                if screenContextAvailable {
                    chat.useScreenContext.toggle()

                    contextActionStatus =
                        chat.useScreenContext
                        ? "SCREEN LINKED"
                        : "SCREEN MUTED"
                } else {
                    captureScreenForChat()
                }
            }

            tacticalIconButton(
                icon:
                    "camera.viewfinder",
                help:
                    "Capture screen now"
            ) {
                captureScreenForChat()
            }

            tacticalIconButton(
                icon:
                    vision.liveScreenVisionEnabled
                    ? "stop.circle"
                    : "wave.3.right.circle",
                active:
                    vision.liveScreenVisionEnabled,
                help:
                    vision.liveScreenVisionEnabled
                    ? "Stop Live Screen"
                    : "Start Live Screen"
            ) {
                if vision.liveScreenVisionEnabled {
                    vision.stopLiveScreenVision()

                    contextActionStatus =
                        "LIVE SCREEN STOPPED"
                } else {
                    vision.startLiveScreenVision()
                    chat.useScreenContext =
                        true

                    contextActionStatus =
                        "LIVE SCREEN ACTIVE"
                }
            }
        }
    }

    private var documentContextControl: some View {
        HStack(spacing: 3) {
            contextChip(
                title:
                    chat.useDocumentContext
                    ? shortDocumentName
                    : "DOCUMENT",
                icon: "doc.text",
                active:
                    chat.useDocumentContext,
                available:
                    chat.useDocumentContext
            ) {
                if chat.useDocumentContext {
                    chat.useDocumentContext.toggle()

                    contextActionStatus =
                        chat.useDocumentContext
                        ? "DOCUMENT LINKED"
                        : "DOCUMENT MUTED"
                } else {
                    attachDocument()
                }
            }

            tacticalIconButton(
                icon: "paperclip",
                help:
                    "Attach document"
            ) {
                attachDocument()
            }

            if chat.useDocumentContext {
                tacticalIconButton(
                    icon: "xmark",
                    danger: true,
                    help:
                        "Detach document"
                ) {
                    chat.detachDocument()

                    contextActionStatus =
                        "DOCUMENT DETACHED"
                }
            }
        }
    }

    private func tacticalIconButton(
        icon: String,
        active: Bool = false,
        danger: Bool = false,
        help: String,
        action:
            @escaping () -> Void
    ) -> some View {

        let foreground: Color =
            danger
            ? Color.red.opacity(0.62)
            : (
                active
                ? Color.yellow.opacity(0.74)
                : Color.green.opacity(0.42)
            )

        let border: Color =
            danger
            ? Color.red.opacity(0.14)
            : (
                active
                ? Color.yellow.opacity(0.16)
                : Color.green.opacity(0.08)
            )

        return Button(
            action: action
        ) {
            Image(
                systemName: icon
            )
            .font(
                .system(
                    size: 7,
                    weight: .bold
                )
            )
            .foregroundStyle(
                foreground
            )
            .frame(
                width: 22,
                height: 22
            )
            .background(
                Color.black.opacity(0.28)
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 5
                )
                .stroke(
                    border,
                    lineWidth: 1
                )
            )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func contextChip(
        title: String,
        icon: String,
        active: Bool,
        available: Bool,
        action:
            @escaping () -> Void
    ) -> some View {

        let foreground: Color =
            active
            ? Color.green.opacity(0.82)
            : (
                available
                ? Color.green.opacity(0.40)
                : Color.gray.opacity(0.34)
            )

        let border: Color =
            active
            ? Color.green.opacity(0.22)
            : Color.green.opacity(0.07)

        return Button(
            action: action
        ) {
            HStack(spacing: 5) {
                Circle()
                    .fill(
                        active
                        ? Color.green
                        : (
                            available
                            ? Color.gray
                            : Color.red.opacity(0.45)
                        )
                    )
                    .frame(
                        width: 4,
                        height: 4
                    )

                Image(
                    systemName: icon
                )
                .font(
                    .system(
                        size: 6.5,
                        weight: .semibold
                    )
                )

                Text(title)
                    .font(
                        .system(
                            size: 6,
                            weight: .bold,
                            design: .monospaced
                        )
                    )
                    .lineLimit(1)
            }
            .foregroundStyle(
                foreground
            )
            .padding(
                .horizontal,
                8
            )
            .frame(
                height: 22
            )
            .background(
                Color.green.opacity(
                    active
                    ? 0.055
                    : 0.012
                )
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 5
                )
                .stroke(
                    border,
                    lineWidth: 1
                )
            )
        }
        .buttonStyle(.plain)
    }

    private var contextDetails: some View {
        VStack(
            alignment: .leading,
            spacing: 7
        ) {
            HStack {
                Text(
                    "ACTIVE CONTEXT BUS"
                )
                .font(
                    .system(
                        size: 6.2,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.48)
                )

                Spacer()

                Text(
                    "\(activeContextCount) ACTIVE"
                )
                .font(
                    .system(
                        size: 5.8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.30)
                )
            }

            contextDetailRow(
                title: "VISION",
                status:
                    chat.useVisionContext
                    ? "ATTACHED"
                    : (
                        visionContextAvailable
                        ? "READY"
                        : "EMPTY"
                    ),
                detail:
                    visionContextAvailable
                    ? visionSourceTitle
                    : "Choose an image or use a Vision result.",
                actionTitle:
                    "IMAGE"
            ) {
                attachVisionImage()
            }

            contextDetailRow(
                title: "SCREEN",
                status:
                    vision.liveScreenVisionEnabled
                    ? "LIVE"
                    : (
                        screenContextAvailable
                        ? "SNAPSHOT"
                        : "EMPTY"
                    ),
                detail:
                    screenContextAvailable
                    ? screenSummaryPreview
                    : "Capture the screen or start Live Screen.",
                actionTitle:
                    "CAPTURE"
            ) {
                captureScreenForChat()
            }

            contextDetailRow(
                title: "DOCUMENT",
                status:
                    chat.useDocumentContext
                    ? "ATTACHED"
                    : "EMPTY",
                detail:
                    chat.useDocumentContext
                    ? "\(chat.documentName) // \(chat.documentText.count) chars"
                    : "Attach TXT, code, or a text-based PDF.",
                actionTitle:
                    "ATTACH"
            ) {
                attachDocument()
            }
        }
        .padding(9)
        .background(
            LinearGradient(
                colors: [
                    Color.black.opacity(0.60),
                    Color.green.opacity(0.018)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 6
            )
            .stroke(
                Color.green.opacity(0.08),
                lineWidth: 1
            )
        )
    }

    private func contextDetailRow(
        title: String,
        status: String,
        detail: String,
        actionTitle: String,
        action:
            @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            VStack(
                alignment: .leading,
                spacing: 2
            ) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(
                            .system(
                                size: 5.8,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.42)
                        )

                    Text(status)
                        .font(
                            .system(
                                size: 5.5,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            status == "EMPTY"
                            ? Color.gray.opacity(0.40)
                            : Color.green.opacity(0.58)
                        )
                }

                Text(detail)
                    .font(
                        .system(
                            size: 6,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.36)
                    )
                    .lineLimit(2)
            }

            Spacer()

            Button(
                actionTitle,
                action: action
            )
            .buttonStyle(.plain)
            .font(
                .system(
                    size: 5.7,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.48)
            )
        }
        .padding(.vertical, 2)
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(
                    alignment: .leading,
                    spacing: 9
                ) {
                    if chat.messages.isEmpty {
                        emptyState
                    } else {
                        ForEach(
                            chat.messages
                        ) { message in
                            messageCard(
                                message
                            )
                            .id(
                                message.id
                            )
                        }
                    }

                    if isBusy {
                        activityCard
                            .id(
                                "jarvis-activity"
                            )
                    }
                }
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .padding(10)
            }
            .onChange(
                of: chat.messages.count
            ) { _, _ in
                scrollToBottom(
                    proxy
                )
            }
            .onChange(
                of: isBusy
            ) { _, _ in
                scrollToBottom(
                    proxy
                )
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            Color.black.opacity(0.62)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 8
            )
            .stroke(
                Color.green.opacity(0.12),
                lineWidth: 1
            )
        )
    }

    private var emptyState: some View {
        VStack(
            alignment: .leading,
            spacing: 5
        ) {
            Text("JARVIS CHAT // CONTEXT CORE")
                .font(
                    .system(
                        size: 8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.52)
                )

            Text(
                "Ready. Link Vision, Screen, or Document context — or ask JARVIS directly."
            )
            .font(
                .system(
                    size: 7.5,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.25)
            )
        }
        .padding(.top, 4)
    }

    private var activityCard: some View {
        HStack(spacing: 7) {
            ProgressView()
                .controlSize(.small)

            Text(
                status.rawValue
                + " // QWEN"
            )
            .font(
                .system(
                    size: 6.5,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.yellow.opacity(0.62)
            )

            Spacer()

            Button("STOP") {
                stopGeneration()
            }
            .buttonStyle(.plain)
            .font(
                .system(
                    size: 6.5,
                    weight: .bold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.red.opacity(0.82)
            )
        }
        .padding(8)
        .background(
            Color.yellow.opacity(0.025)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 6
            )
            .stroke(
                Color.yellow.opacity(0.10),
                lineWidth: 1
            )
        )
    }

    @ViewBuilder
    private func messageCard(
        _ message:
            JarvisChatMessage
    ) -> some View {
        let isUser =
            message.role == .user

        VStack(
            alignment: .leading,
            spacing: 6
        ) {
            HStack {
                Text(
                    isUser
                    ? "YOU"
                    : "JARVIS"
                )
                .font(
                    .system(
                        size: 6.5,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    isUser
                    ? Color.green.opacity(0.44)
                    : Color.green.opacity(0.74)
                )

                Text(
                    timeString(
                        message.createdAt
                    )
                )
                .font(
                    .system(
                        size: 5.8,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.18)
                )

                Spacer()

                if isUser {
                    miniButton(
                        "EDIT"
                    ) {
                        edit(message)
                    }
                } else {
                    miniButton(
                        "COPY"
                    ) {
                        copyText(
                            message.text
                        )
                    }
                }
            }

            Text(
                message.text
            )
            .font(
                .system(
                    size: 8.7,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                isUser
                ? Color.green.opacity(0.68)
                : Color.green.opacity(0.92)
            )
            .textSelection(
                .enabled
            )
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )

            if !isUser {
                assistantActions(
                    message
                )
            }
        }
        .padding(9)
        .background(
            Color.green.opacity(
                isUser
                ? 0.020
                : 0.038
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 7
            )
            .stroke(
                Color.green.opacity(
                    isUser
                    ? 0.07
                    : 0.12
                ),
                lineWidth: 1
            )
        )
    }

    private func assistantActions(
        _ message:
            JarvisChatMessage
    ) -> some View {
        HStack(spacing: 9) {
            miniButton(
                "REGENERATE"
            ) {
                regenerate()
            }

            miniButton(
                "EXPAND"
            ) {
                transform(
                    message,
                    action:
                        "Expand this answer with more useful detail."
                )
            }

            miniButton(
                "SHORTEN"
            ) {
                transform(
                    message,
                    action:
                        "Rewrite this answer more concisely."
                )
            }

            miniButton(
                "EXPLAIN"
            ) {
                transform(
                    message,
                    action:
                        "Explain this answer more clearly and step by step."
                )
            }

            Spacer()
        }
    }

    private func miniButton(
        _ title: String,
        action:
            @escaping () -> Void
    ) -> some View {
        Button(
            title,
            action: action
        )
        .buttonStyle(.plain)
        .font(
            .system(
                size: 5.8,
                weight: .bold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            Color.green.opacity(0.38)
        )
    }

    private var composer: some View {
        HStack(
            alignment: .bottom,
            spacing: 8
        ) {
            VStack(
                alignment: .leading,
                spacing: 4
            ) {
                if editingMessageID != nil {
                    HStack {
                        Text(
                            "EDITING COMMAND // MODIFY AND RESEND"
                        )
                        .font(
                            .system(
                                size: 5.8,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.yellow.opacity(0.65)
                        )

                        Spacer()

                        Button(
                            "CANCEL EDIT"
                        ) {
                            editingMessageID = nil
                            input = ""
                        }
                        .buttonStyle(.plain)
                        .font(
                            .system(
                                size: 5.8,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.yellow.opacity(0.55)
                        )
                    }
                }

                ZStack(
                    alignment: .topLeading
                ) {
                    TextEditor(
                        text: $input
                    )
                    .font(
                        .system(
                            size: 8.7,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.90)
                    )
                    .scrollContentBackground(
                        .hidden
                    )
                    .padding(
                        .horizontal,
                        5
                    )
                    .padding(
                        .vertical,
                        3
                    )
                    .background(
                        Color.black.opacity(0.68)
                    )

                    if input.isEmpty {
                        Text(
                            "Message JARVIS..."
                        )
                        .font(
                            .system(
                                size: 8,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.24)
                        )
                        .padding(
                            .leading,
                            10
                        )
                        .padding(
                            .top,
                            8
                        )
                        .allowsHitTesting(
                            false
                        )
                    }
                }
                .frame(
                    height: 54
                )
                .overlay(
                    RoundedRectangle(
                        cornerRadius: 7
                    )
                    .stroke(
                        editingMessageID == nil
                        ? Color.green.opacity(0.14)
                        : Color.yellow.opacity(0.28),
                        lineWidth: 1
                    )
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 7
                    )
                )
            }

            if isBusy {
                actionButton(
                    title: "STOP",
                    icon: "stop.circle.fill",
                    danger: true
                ) {
                    stopGeneration()
                }
            } else {
                actionButton(
                    title:
                        editingMessageID == nil
                        ? "SEND"
                        : "RESEND",
                    icon:
                        "arrow.up.circle.fill",
                    danger: false
                ) {
                    send()
                }
                .disabled(
                    trimmedInput.isEmpty
                )
            }
        }
    }

    private func actionButton(
        title: String,
        icon: String,
        danger: Bool,
        action:
            @escaping () -> Void
    ) -> some View {
        let foregroundColor: Color =
            danger
            ? Color.red.opacity(0.86)
            : Color.green.opacity(0.84)

        let backgroundColor: Color =
            danger
            ? Color.red.opacity(0.045)
            : Color.green.opacity(0.05)

        let borderColor: Color =
            danger
            ? Color.red.opacity(0.18)
            : Color.green.opacity(0.15)

        return Button(
            action: action
        ) {
            actionButtonLabel(
                title: title,
                icon: icon,
                foregroundColor:
                    foregroundColor,
                backgroundColor:
                    backgroundColor,
                borderColor:
                    borderColor
            )
        }
        .buttonStyle(.plain)
    }

    private func actionButtonLabel(
        title: String,
        icon: String,
        foregroundColor: Color,
        backgroundColor: Color,
        borderColor: Color
    ) -> some View {
        VStack(spacing: 4) {
            Image(
                systemName: icon
            )

            Text(title)
        }
        .font(
            .system(
                size: 6.5,
                weight: .bold,
                design: .monospaced
            )
        )
        .foregroundStyle(
            foregroundColor
        )
        .frame(
            width: 72,
            height: 54
        )
        .background(
            backgroundColor
        )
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

    private var artifactShelf: some View {
        VStack(
            alignment: .leading,
            spacing: 4
        ) {
            HStack {
                Text(
                    "GENERATED FILES"
                )
                .font(
                    .system(
                        size: 5.8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.28)
                )

                Spacer()

                if !artifactError.isEmpty {
                    Text(
                        artifactError
                    )
                    .font(
                        .system(
                            size: 5.6,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.red.opacity(0.62)
                    )
                }
            }

            if let artifact =
                chat.artifacts.first {
                HStack(spacing: 8) {
                    Image(
                        systemName:
                            "doc.text"
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.55)
                    )

                    Text(
                        artifact.fileName
                    )
                    .font(
                        .system(
                            size: 6.4,
                            weight: .semibold,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.58)
                    )
                    .lineLimit(1)

                    Spacer()

                    miniButton(
                        "OPEN"
                    ) {
                        ChatArtifactManager
                            .shared
                            .open(
                                path:
                                    artifact.path
                            )
                    }

                    miniButton(
                        "REVEAL"
                    ) {
                        ChatArtifactManager
                            .shared
                            .revealInFinder(
                                path:
                                    artifact.path
                            )
                    }

                    miniButton(
                        "COPY PATH"
                    ) {
                        copyText(
                            artifact.path
                        )
                    }
                }
                .padding(
                    .horizontal,
                    8
                )
                .frame(
                    height: 25
                )
                .background(
                    Color.green.opacity(0.022)
                )
                .overlay(
                    RoundedRectangle(
                        cornerRadius: 5
                    )
                    .stroke(
                        Color.green.opacity(0.08),
                        lineWidth: 1
                    )
                )
            } else {
                Text(
                    "No generated files yet."
                )
                .font(
                    .system(
                        size: 6,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.18)
                )
            }
        }
    }

    private var footer: some View {
        HStack {
            Text(
                "LOCAL AI // QWEN3:8B"
            )
            .font(
                .system(
                    size: 6,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.24)
            )

            Spacer()

            Text(
                "AUTOSAVE ● FILE ARTIFACTS ● NO AUTOMATIC TTS"
            )
            .font(
                .system(
                    size: 6,
                    weight: .semibold,
                    design: .monospaced
                )
            )
            .foregroundStyle(
                Color.green.opacity(0.28)
            )
        }
    }

    private var visionContextAvailable: Bool {
        if vision.lastAnalysis != nil {
            return true
        }

        return
            !visionState
                .visualQAContextSummary
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .isEmpty
            || !visionState
                .visualQARecognizedText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .isEmpty
            || !visionState
                .ocrText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .isEmpty
    }

    private var screenContextAvailable: Bool {
        if !vision
            .liveScreenSummary
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
            )
            .isEmpty {
            return true
        }

        return vision.lastAnalysis != nil
    }

    private var visionSourceTitle: String {
        let title =
            visionState
                .visualQASourceTitle
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        if !title.isEmpty {
            return title
        }

        if let url =
                visionState
                    .selectedImageURL {
            return url.lastPathComponent
        }

        return "LAST VISION RESULT"
    }

    private var screenSummaryPreview: String {
        var text =
            vision
                .liveScreenSummary
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        if text.isEmpty,
           let last =
                vision.lastAnalysis {
            text =
                last.summary
        }

        return String(
            text.prefix(160)
        )
    }

    private var shortDocumentName: String {
        let name =
            chat.documentName

        if name.count <= 13 {
            return name.uppercased()
        }

        return String(
            name.prefix(10)
        )
        .uppercased()
        + "…"
    }

    private var activeContextCount: Int {
        var count = 1

        if chat.useVisionContext {
            count += 1
        }

        if chat.useScreenContext {
            count += 1
        }

        if chat.useDocumentContext {
            count += 1
        }

        return count
    }

    private var statusColor: Color {
        switch status {
        case .idle:
            return .green

        case .readingVision,
             .readingScreen,
             .readingDocument,
             .thinking,
             .generating,
             .creatingFile,
             .saving:
            return .yellow

        case .stopped:
            return .orange

        case .error:
            return .red
        }
    }

    private var trimmedInput: String {
        input.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    private func send() {
        let message =
            trimmedInput

        guard !message.isEmpty,
              !isBusy else {
            return
        }

        editingMessageID = nil
        input = ""

        chat.appendUser(
            message
        )

        if shouldAutoCaptureScreen(
            message
        ) {
            captureAndRoute(
                message:
                    message
            )
            return
        }

        if looksLikeFileRequest(
            message
        ) {
            runArtifactGeneration(
                userText:
                    message
            )
        } else {
            runAI(
                userText:
                    message,
                extraInstruction:
                    nil
            )
        }
    }

    private func shouldAutoCaptureScreen(
        _ message: String
    ) -> Bool {
        if chat.useScreenContext {
            return false
        }

        let lower =
            message.lowercased()

        let screenTerms = [
            "my screen",
            "current screen",
            "on screen",
            "what do you see",
            "what's on my screen",
            "whats on my screen",
            "ekran",
            "na ekranie",
            "co widzisz",
            "co jest na ekranie"
        ]

        return screenTerms.contains {
            lower.contains($0)
        }
    }

    private func captureAndRoute(
        message: String
    ) {
        generationTask =
            Task { @MainActor in
                do {
                    status =
                        .readingScreen

                    await vision
                        .analyzeCurrentScreen()

                    try Task
                        .checkCancellation()

                    guard vision.lastAnalysis
                            != nil
                    else {
                        status =
                            .error

                        chat.appendJarvis(
                            "SCREEN CONTEXT ERROR // I could not capture the current screen."
                        )

                        generationTask =
                            nil
                        return
                    }

                    chat.useScreenContext =
                        true

                    generationTask =
                        nil

                    if looksLikeFileRequest(
                        message
                    ) {
                        runArtifactGeneration(
                            userText:
                                message
                        )
                    } else {
                        runAI(
                            userText:
                                message,
                            extraInstruction:
                                nil
                        )
                    }

                } catch is CancellationError {
                    status =
                        .stopped

                    generationTask =
                        nil

                } catch {
                    status =
                        .error

                    generationTask =
                        nil
                }
            }
    }

    private func runArtifactGeneration(
        userText: String
    ) {
        stopGeneration(
            silent: true
        )

        generationTask =
            Task { @MainActor in
                do {
                    status =
                        .thinking

                    let context =
                        buildContextText()

                    let firstPrompt =
                        artifactPrompt(
                            userText:
                                userText,
                            context:
                                context,
                            compilerFeedback:
                                nil
                        )

                    status =
                        .generating

                    var raw =
                        try await AIManager
                            .shared
                            .ask(
                                firstPrompt,
                                includeSharedContext:
                                    false
                            )

                    try Task.checkCancellation()

                    guard var artifact =
                            ChatArtifactManager
                                .shared
                                .parseStructuredArtifact(
                                    from: raw,
                                    fallbackRequest:
                                        userText
                                )
                    else {
                        status =
                            .error

                        chat.appendJarvis(
                            "I couldn't build a valid file payload. Try the request again."
                        )

                        generationTask =
                            nil

                        return
                    }

                    if artifact.fileName
                        .lowercased()
                        .hasSuffix(
                            ".swift"
                        ) {
                        status =
                            .creatingFile

                        var validation =
                            await ChatArtifactManager
                                .shared
                                .validate(
                                    artifact:
                                        artifact
                                )

                        var repairAttempt =
                            0

                        while !validation.success
                                && repairAttempt < 2 {
                            try Task
                                .checkCancellation()

                            repairAttempt += 1

                            status =
                                .thinking

                            let repairPrompt =
                                artifactPrompt(
                                    userText:
                                        userText,
                                    context:
                                        context,
                                    compilerFeedback:
                                        validation.output
                                )

                            status =
                                .generating

                            raw =
                                try await AIManager
                                    .shared
                                    .ask(
                                        repairPrompt,
                                        includeSharedContext:
                                            false
                                    )

                            guard let repaired =
                                    ChatArtifactManager
                                        .shared
                                        .parseStructuredArtifact(
                                            from:
                                                raw,
                                            fallbackRequest:
                                                userText
                                        )
                            else {
                                break
                            }

                            artifact =
                                repaired

                            status =
                                .creatingFile

                            validation =
                                await ChatArtifactManager
                                    .shared
                                    .validate(
                                        artifact:
                                            artifact
                                    )
                        }

                        guard validation.success else {
                            status =
                                .error

                            chat.appendJarvis(
                                "SWIFT BUILD CHECK FAILED // I did not save a broken file.\n\n\(validation.output)"
                            )

                            generationTask =
                                nil

                            return
                        }
                    }

                    try Task.checkCancellation()

                    status =
                        .saving

                    let url =
                        try ChatArtifactManager
                            .shared
                            .save(
                                artifact:
                                    artifact
                            )

                    chat.addArtifact(
                        fileName:
                            url.lastPathComponent,
                        path:
                            url.path
                    )

                    chat.appendJarvis(
                        "FILE READY // \(url.lastPathComponent)\nSaved and ready to open."
                    )

                    status =
                        .idle

                    generationTask =
                        nil

                } catch is CancellationError {
                    status =
                        .stopped

                    generationTask =
                        nil

                } catch {
                    status =
                        .error

                    chat.appendJarvis(
                        "FILE GENERATION ERROR // \(error.localizedDescription)"
                    )

                    generationTask =
                        nil
                }
            }
    }

    private func artifactPrompt(
        userText: String,
        context: String,
        compilerFeedback: String?
    ) -> String {
        var prompt = """
        You are the FILE GENERATION ENGINE inside JARVIS for macOS.

        The user is asking for an ACTUAL FILE, not a tutorial and not code to copy manually.

        USER REQUEST:
        \(userText)

        ATTACHED CONTEXT:
        \(context.isEmpty ? "NONE" : context)

        REQUIREMENTS:
        - Produce the complete contents of exactly one file.
        - The file must directly satisfy the request.
        - If this is Swift and the user did not explicitly ask for iOS, target macOS.
        - For macOS Swift, use Foundation / SwiftUI / AppKit as appropriate.
        - Do NOT import UIKit unless the user explicitly asks for iOS/UIKit.
        - Make the file compile/type-check when possible.
        - Do not include explanations before or after the payload.

        OUTPUT FORMAT — EXACTLY:
        FILE_NAME: filename.ext
        FILE_CONTENT_START
        <complete raw file contents>
        FILE_CONTENT_END
        """

        if let compilerFeedback,
           !compilerFeedback.isEmpty {
            prompt += """

            THE PREVIOUS SWIFT VERSION FAILED `swiftc -typecheck`.

            COMPILER OUTPUT:
            \(compilerFeedback)

            Fix every compiler error and return the COMPLETE corrected file again in the exact format above.
            """
        }

        return prompt
    }

    private func runAI(
        userText: String,
        extraInstruction: String?
    ) {
        stopGeneration(
            silent: true
        )

        generationTask =
            Task { @MainActor in
                do {
                    let context =
                        buildContextText()

                    status =
                        nextContextStatus()

                    if !context.isEmpty {
                        try await Task.sleep(
                            for:
                                .milliseconds(180)
                        )
                    }

                    try Task.checkCancellation()

                    status =
                        .thinking

                    let prompt =
                        buildPrompt(
                            userText:
                                userText,
                            context:
                                context,
                            extraInstruction:
                                extraInstruction
                        )

                    status =
                        .generating

                    let answer =
                        try await AIManager
                            .shared
                            .ask(
                                prompt,
                                includeSharedContext:
                                    false
                            )
                            .trimmingCharacters(
                                in:
                                    .whitespacesAndNewlines
                            )

                    try Task.checkCancellation()

                    if !answer.isEmpty {
                        chat.appendJarvis(
                            answer
                        )
                    }

                    status =
                        .idle

                    generationTask =
                        nil

                } catch is CancellationError {
                    status =
                        .stopped

                    generationTask =
                        nil

                } catch {
                    if Task.isCancelled {
                        status =
                            .stopped
                    } else {
                        print(
                            "JARVIS CHAT ERROR:",
                            error
                                .localizedDescription
                        )

                        status =
                            .error

                        chat.appendJarvis(
                            "Chat is currently unavailable."
                        )
                    }

                    generationTask =
                        nil
                }
            }
    }

    private func buildPrompt(
        userText: String,
        context: String,
        extraInstruction: String?
    ) -> String {
        var prompt = """
        You are JARVIS inside a native macOS assistant.

        CHAT MODE:
        \(chat.mode.rawValue)

        MODE INSTRUCTION:
        \(chat.mode.instruction)

        IMPORTANT ACTION RULES:
        - Use attached VISION, SCREEN, and DOCUMENT context only when it is present below.
        - Never claim you can see a screen/image/document unless that context is included.
        - If the user asks you to create/save/generate a code or plain-text file, produce exactly one fenced code block containing the complete file contents.
        - For such a file request, end the response with exactly:
          JARVIS_FILE: filename.ext
        - Choose a sensible filename and extension when the user did not provide one.
        - Supported generated artifacts here are code/text formats such as swift, py, js, ts, html, css, json, md, txt, sh, yaml, yml, xml, csv.
        - Do not say a file was saved unless the app actually saves it after your response.

        ATTACHED CONTEXT:
        \(context.isEmpty ? "NONE" : context)

        USER MESSAGE:
        \(userText)
        """

        if let extraInstruction {
            prompt += """

            ACTION:
            \(extraInstruction)
            """
        }

        return prompt
    }

    private func buildContextText() -> String {

        let core =
            JarvisContextCore.shared

        var parts:
            [String] = []

        // The chips remain authoritative:
        // Core owns the data, Chat decides which shared context
        // is allowed into this particular request.

        if chat.useVisionContext {

            let summary =
                core
                    .activeVisualSummary
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )

            let recognized =
                core
                    .activeVisualRecognizedText
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )

            let labels =
                core.activeVisualLabels

            if !summary.isEmpty
                || !recognized.isEmpty
                || !labels.isEmpty {

                var visionPart = """
                [VISION CONTEXT]
                TOOL: \(core.activeVisionTool.rawValue)
                SOURCE: \(core.activeVisualSourceTitle.isEmpty ? "UNKNOWN" : core.activeVisualSourceTitle)
                SUMMARY:
                \(summary.isEmpty ? "No summary available." : summary)
                """

                if !recognized.isEmpty {
                    visionPart += """

                    RECOGNIZED TEXT:
                    \(recognized)
                    """
                }

                if !labels.isEmpty {
                    visionPart += """

                    DETECTED LABELS:
                    \(labels.joined(separator: ", "))
                    """
                }

                parts.append(
                    visionPart
                )
            }
        }

        if chat.useScreenContext {

            let liveSummary =
                core
                    .liveScreenSummary
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )

            let visualSummary =
                core
                    .activeVisualSummary
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )

            let screenSummary =
                !liveSummary.isEmpty
                ? liveSummary
                : (
                    core.activeVisionTool == .screenVision
                    || core.activeVisionTool == .liveScreen
                    ? visualSummary
                    : ""
                )

            if !screenSummary.isEmpty {

                var screenPart = """
                [SCREEN CONTEXT]
                MODE: \(core.liveScreenEnabled ? "LIVE" : "SNAPSHOT")
                \(screenSummary)
                """

                if core.activeVisionTool == .screenVision
                    || core.activeVisionTool == .liveScreen {

                    let recognized =
                        core
                            .activeVisualRecognizedText
                            .trimmingCharacters(
                                in:
                                    .whitespacesAndNewlines
                            )

                    if !recognized.isEmpty {
                        screenPart += """

                        SCREEN OCR:
                        \(recognized)
                        """
                    }
                }

                parts.append(
                    screenPart
                )
            }
        }

        if chat.useDocumentContext {

            let doc =
                core
                    .activeDocumentText
                    .trimmingCharacters(
                        in:
                            .whitespacesAndNewlines
                    )

            if !doc.isEmpty {

                // Keep the existing safety cap so a huge document
                // cannot explode the local model prompt.
                let limited =
                    String(
                        doc.prefix(24000)
                    )

                parts.append(
                    """
                    [DOCUMENT CONTEXT]
                    NAME: \(core.activeDocumentName.isEmpty ? "UNTITLED" : core.activeDocumentName)
                    PATH: \(core.activeDocumentURL?.path ?? chat.documentPath)
                    CONTENT:
                    \(limited)
                    """
                )
            }
        }

        return parts.joined(
            separator:
                "\n\n"
        )
    }

    private func nextContextStatus()
        -> JarvisChatStatus {
        if chat.useDocumentContext {
            return .readingDocument
        }

        if chat.useScreenContext {
            return .readingScreen
        }

        if chat.useVisionContext {
            return .readingVision
        }

        return .thinking
    }

    private func looksLikeFileRequest(
        _ text: String
    ) -> Bool {
        let lower =
            text.lowercased()

        let fileWords = [
            "plik",
            "file",
            "swift",
            ".swift",
            ".py",
            ".js",
            ".ts",
            ".html",
            ".css",
            ".json",
            ".md",
            ".txt",
            ".sh",
            ".yaml",
            ".yml",
            ".xml",
            ".csv"
        ]

        let actionWords = [
            "zrób",
            "stwórz",
            "utwórz",
            "wygeneruj",
            "zapisz",
            "przygotuj",
            "daj",
            "make",
            "create",
            "generate",
            "save",
            "build",
            "write"
        ]

        let hasFile =
            fileWords.contains {
                lower.contains($0)
            }

        let hasAction =
            actionWords.contains {
                lower.contains($0)
            }

        return hasFile
            && hasAction
    }

    private func attachVisionImage() {
        let panel =
            NSOpenPanel()

        panel.title =
            "Attach Image to JARVIS Chat"

        panel.canChooseFiles =
            true

        panel.canChooseDirectories =
            false

        panel.allowsMultipleSelection =
            false

        panel.allowedContentTypes = [
            .image
        ]

        guard panel.runModal()
                == .OK,
              let url =
                panel.url
        else {
            return
        }

        contextActionStatus =
            "ANALYZING IMAGE"

        Task { @MainActor in
            await vision
                .analyzeImage(
                    at: url
                )

            guard let analysis =
                    vision.lastAnalysis
            else {
                contextActionStatus =
                    "VISION ERROR"
                return
            }

            visionState
                .selectedImageURL =
                url

            visionState
                .visualQASourceTitle =
                url.lastPathComponent

            visionState
                .visualQAContextSummary =
                analysis.summary

            visionState
                .visualQARecognizedText =
                analysis.recognizedText

            visionState
                .visualQADetectedLabels =
                analysis.detectedLabels

            chat.useVisionContext =
                true

            contextActionStatus =
                "VISION ATTACHED"
        }
    }

    private func captureScreenForChat() {
        contextActionStatus =
            "CAPTURING SCREEN"

        Task { @MainActor in
            await vision
                .analyzeCurrentScreen()

            guard let analysis =
                    vision.lastAnalysis
            else {
                contextActionStatus =
                    "SCREEN CAPTURE ERROR"
                return
            }

            chat.useScreenContext =
                true

            contextActionStatus =
                "SCREEN ATTACHED"

            if visionState
                .visualQASourceTitle
                .isEmpty {
                visionState
                    .visualQASourceTitle =
                    "SCREEN SNAPSHOT"
            }

            if visionState
                .visualQAContextSummary
                .isEmpty {
                visionState
                    .visualQAContextSummary =
                    analysis.summary
            }
        }
    }

    private func attachDocument() {
        artifactError = ""
        contextActionStatus =
            "SELECT DOCUMENT"

        guard let result =
                ChatArtifactManager
                    .shared
                    .chooseDocument()
        else {
            contextActionStatus = ""
            return
        }

        chat.attachDocument(
            name:
                result.name,
            path:
                result.path,
            text:
                result.text
        )

        contextActionStatus =
            "DOCUMENT ATTACHED"
    }

    private func stopGeneration(
        silent: Bool = false
    ) {
        guard let task =
                generationTask
        else {
            return
        }

        task.cancel()
        generationTask = nil

        if !silent {
            status =
                .stopped
        }
    }

    private func edit(
        _ message:
            JarvisChatMessage
    ) {
        stopGeneration()

        guard let text =
                chat.prepareEdit(
                    messageID:
                        message.id
                )
        else {
            return
        }

        editingMessageID =
            message.id

        input =
            text
    }

    private func regenerate() {
        guard !isBusy,
              let lastUser =
                chat.lastUserMessage()
        else {
            return
        }

        if let last =
            chat.messages.last,
           last.role == .jarvis {
            chat.messages.removeLast()
        }

        runAI(
            userText:
                lastUser,
            extraInstruction:
                "Regenerate the answer."
        )
    }

    private func transform(
        _ message:
            JarvisChatMessage,
        action: String
    ) {
        guard !isBusy else {
            return
        }

        let request = """
        \(action)

        ORIGINAL ANSWER:
        \(message.text)
        """

        chat.appendUser(
            action
        )

        runAI(
            userText:
                request,
            extraInstruction:
                "Return only the improved answer."
        )
    }

    private func copyText(
        _ text: String
    ) {
        NSPasteboard
            .general
            .clearContents()

        NSPasteboard
            .general
            .setString(
                text,
                forType:
                    .string
            )
    }

    private func historyTime(
        _ date: Date
    ) -> String {
        let formatter =
            DateFormatter()

        formatter.dateFormat =
            "HH:mm"

        return formatter.string(
            from: date
        )
    }

    private func timeString(
        _ date: Date
    ) -> String {
        let formatter =
            DateFormatter()

        formatter.dateFormat =
            "HH:mm"

        return formatter.string(
            from: date
        )
    }

    private func scrollToBottom(
        _ proxy:
            ScrollViewProxy
    ) {
        DispatchQueue
            .main
            .async {
                if isBusy {
                    withAnimation {
                        proxy.scrollTo(
                            "jarvis-activity",
                            anchor:
                                .bottom
                        )
                    }
                } else if let last =
                            chat.messages.last {
                    withAnimation {
                        proxy.scrollTo(
                            last.id,
                            anchor:
                                .bottom
                        )
                    }
                }
            }
    }
}
