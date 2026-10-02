import Foundation
import Combine

enum JarvisChatRole: String, Codable {
    case user
    case jarvis
}

enum JarvisChatMode: String, Codable, CaseIterable, Identifiable {
    case general = "GENERAL"
    case study = "STUDY"
    case code = "CODE"
    case vision = "VISION"

    var id: String { rawValue }

    var instruction: String {
        switch self {
        case .general:
            return "Respond as JARVIS: useful, concise, direct, and context-aware."
        case .study:
            return "Act as a study assistant. Explain clearly, teach step by step, and check reasoning."
        case .code:
            return "Act as a coding assistant. Prioritize correct implementation, debugging, and concrete code."
        case .vision:
            return "Act as a visual reasoning assistant. Use attached visual/screen context when available. Never invent missing visual details."
        }
    }
}

struct JarvisChatMessage: Identifiable, Codable, Equatable {
    let id: UUID
    var role: JarvisChatRole
    var text: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        role: JarvisChatRole,
        text: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
    }
}

struct JarvisGeneratedArtifact: Identifiable, Codable, Equatable {
    let id: UUID
    var fileName: String
    var path: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        fileName: String,
        path: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.fileName = fileName
        self.path = path
        self.createdAt = createdAt
    }
}

struct JarvisChatConversation: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var messages: [JarvisChatMessage]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "NEW CHAT",
        messages: [JarvisChatMessage] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.messages = messages
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@MainActor
final class ChatWorkspaceState: ObservableObject {

    static let shared = ChatWorkspaceState()

    @Published var messages: [JarvisChatMessage] = [] {
        didSet {
            guard !isLoadingConversation,
                  !isPersisting else {
                return
            }

            syncActiveConversation()
            save()
        }
    }

    @Published var conversations: [JarvisChatConversation] = [] {
        didSet {
            guard !isLoadingConversation,
                  !isPersisting else {
                return
            }

            save()
        }
    }

    @Published var activeConversationID: UUID? {
        didSet {
            guard !isLoadingConversation,
                  !isPersisting else {
                return
            }

            save()
        }
    }

    @Published var mode: JarvisChatMode = .general {
        didSet { save() }
    }

    @Published var useVisionContext = false {
        didSet { save() }
    }

    @Published var useScreenContext = false {
        didSet { save() }
    }

    @Published var useDocumentContext = false {
        didSet { save() }
    }

    @Published var documentName = "" {
        didSet { save() }
    }

    @Published var documentPath = "" {
        didSet { save() }
    }

    @Published var documentText = "" {
        didSet { save() }
    }

    @Published var artifacts: [JarvisGeneratedArtifact] = [] {
        didSet { save() }
    }

    private var isLoadingConversation = false
    private var isPersisting = false

    private let defaults = UserDefaults.standard

    private let conversationsKey = "jarvis.chat.v7.conversations"
    private let activeConversationKey = "jarvis.chat.v7.activeConversation"
    private let modeKey = "jarvis.chat.v3.mode"
    private let visionKey = "jarvis.chat.v3.context.vision"
    private let screenKey = "jarvis.chat.v3.context.screen"
    private let documentEnabledKey = "jarvis.chat.v3.context.document.enabled"
    private let documentNameKey = "jarvis.chat.v3.context.document.name"
    private let documentPathKey = "jarvis.chat.v3.context.document.path"
    private let documentTextKey = "jarvis.chat.v3.context.document.text"
    private let artifactsKey = "jarvis.chat.v3.artifacts"
    private let legacyMessagesKey = "jarvis.chat.v3.messages"

    private init() {
        load()
    }

    func newChat() {
        syncActiveConversation()

        let conversation =
            JarvisChatConversation()

        isLoadingConversation = true

        conversations.insert(
            conversation,
            at: 0
        )

        activeConversationID =
            conversation.id

        messages = []

        isLoadingConversation = false

        save()
    }

    func selectConversation(
        _ id: UUID
    ) {
        guard id != activeConversationID,
              let conversation =
                conversations.first(
                    where: { $0.id == id }
                )
        else {
            return
        }

        syncActiveConversation()

        isLoadingConversation = true

        activeConversationID =
            conversation.id

        messages =
            conversation.messages

        isLoadingConversation = false

        save()
    }

    func deleteConversation(
        _ id: UUID
    ) {
        let deletingActive =
            id == activeConversationID

        conversations.removeAll(
            where: { $0.id == id }
        )

        guard deletingActive else {
            save()
            return
        }

        if let first =
            conversations.first {
            selectConversation(
                first.id
            )
        } else {
            newChat()
        }
    }

    func renameConversation(
        _ id: UUID,
        title: String
    ) {
        guard let index =
                conversations.firstIndex(
                    where: { $0.id == id }
                )
        else {
            return
        }

        let cleaned =
            title
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        guard !cleaned.isEmpty else {
            return
        }

        conversations[index].title =
            String(cleaned.prefix(42))

        conversations[index].updatedAt =
            Date()

        save()
    }

    @discardableResult
    func appendUser(
        _ text: String
    ) -> UUID {
        ensureConversation()

        let message =
            JarvisChatMessage(
                role: .user,
                text: text
            )

        messages.append(
            message
        )

        autoTitleIfNeeded(
            from: text
        )

        return message.id
    }

    func appendJarvis(
        _ text: String
    ) {
        ensureConversation()

        messages.append(
            JarvisChatMessage(
                role: .jarvis,
                text: text
            )
        )
    }

    func prepareEdit(
        messageID: UUID
    ) -> String? {
        guard let index =
                messages.firstIndex(
                    where: {
                        $0.id == messageID
                        && $0.role == .user
                    }
                )
        else {
            return nil
        }

        let text =
            messages[index].text

        messages =
            Array(
                messages.prefix(index)
            )

        return text
    }

    func lastUserMessage() -> String? {
        messages.last(
            where: {
                $0.role == .user
            }
        )?.text
    }

    func attachDocument(
        name: String,
        path: String,
        text: String
    ) {
        documentName = name
        documentPath = path
        documentText = text
        useDocumentContext = true

        JarvisContextCore
            .shared
            .setDocumentContext(
                name: name,
                url:
                    path.isEmpty
                    ? nil
                    : URL(fileURLWithPath: path),
                text: text
            )
    }

    func detachDocument() {
        useDocumentContext = false
        documentName = ""
        documentPath = ""
        documentText = ""

        JarvisContextCore
            .shared
            .clearDocumentContext()
    }

    func addArtifact(
        fileName: String,
        path: String
    ) {
        artifacts.insert(
            JarvisGeneratedArtifact(
                fileName: fileName,
                path: path
            ),
            at: 0
        )

        if artifacts.count > 25 {
            artifacts =
                Array(
                    artifacts.prefix(25)
                )
        }
    }

    private func ensureConversation() {
        if activeConversationID == nil {
            newChat()
        }
    }

    private func autoTitleIfNeeded(
        from firstUserText: String
    ) {
        guard let id =
                activeConversationID,
              let index =
                conversations.firstIndex(
                    where: { $0.id == id }
                )
        else {
            return
        }

        let current =
            conversations[index].title

        guard current == "NEW CHAT"
                || current.isEmpty
        else {
            return
        }

        let oneLine =
            firstUserText
                .replacingOccurrences(
                    of: "\n",
                    with: " "
                )
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        conversations[index].title =
            String(
                oneLine.prefix(36)
            )
            .uppercased()

        conversations[index].updatedAt =
            Date()
    }

    private func syncActiveConversation() {
        guard let id =
                activeConversationID,
              let index =
                conversations.firstIndex(
                    where: { $0.id == id }
                )
        else {
            return
        }

        let wasPersisting =
            isPersisting

        isPersisting =
            true

        conversations[index].messages =
            messages

        conversations[index].updatedAt =
            Date()

        isPersisting =
            wasPersisting
    }

    private func save() {
        guard !isPersisting else {
            return
        }

        isPersisting =
            true

        defer {
            isPersisting =
                false
        }

        /*
         Update the active conversation directly while persistence
         callbacks are suppressed. This prevents:
         conversations.didSet -> save() -> sync -> conversations.didSet
         from recursively calling itself until the app crashes.
        */
        if let id =
                activeConversationID,
           let index =
                conversations.firstIndex(
                    where: { $0.id == id }
                ) {
            conversations[index].messages =
                messages

            conversations[index].updatedAt =
                Date()
        }

        if let data =
            try? JSONEncoder()
                .encode(
                    conversations
                ) {
            defaults.set(
                data,
                forKey:
                    conversationsKey
            )
        }

        if let data =
            try? JSONEncoder()
                .encode(
                    artifacts
                ) {
            defaults.set(
                data,
                forKey:
                    artifactsKey
            )
        }

        defaults.set(
            activeConversationID?
                .uuidString,
            forKey:
                activeConversationKey
        )

        defaults.set(
            mode.rawValue,
            forKey:
                modeKey
        )

        defaults.set(
            useVisionContext,
            forKey:
                visionKey
        )

        defaults.set(
            useScreenContext,
            forKey:
                screenKey
        )

        defaults.set(
            useDocumentContext,
            forKey:
                documentEnabledKey
        )

        defaults.set(
            documentName,
            forKey:
                documentNameKey
        )

        defaults.set(
            documentPath,
            forKey:
                documentPathKey
        )

        defaults.set(
            documentText,
            forKey:
                documentTextKey
        )
    }

    private func load() {
        isLoadingConversation =
            true

        if let rawMode =
            defaults.string(
                forKey:
                    modeKey
            ),
           let loadedMode =
            JarvisChatMode(
                rawValue:
                    rawMode
            ) {
            mode =
                loadedMode
        }

        if let data =
            defaults.data(
                forKey:
                    artifactsKey
            ),
           let loaded =
            try? JSONDecoder()
                .decode(
                    [
                        JarvisGeneratedArtifact
                    ].self,
                    from:
                        data
                ) {
            artifacts =
                loaded
        }

        useVisionContext =
            defaults.bool(
                forKey:
                    visionKey
            )

        useScreenContext =
            defaults.bool(
                forKey:
                    screenKey
            )

        useDocumentContext =
            defaults.bool(
                forKey:
                    documentEnabledKey
            )

        documentName =
            defaults.string(
                forKey:
                    documentNameKey
            )
            ?? ""

        documentPath =
            defaults.string(
                forKey:
                    documentPathKey
            )
            ?? ""

        documentText =
            defaults.string(
                forKey:
                    documentTextKey
            )
            ?? ""

        if let data =
            defaults.data(
                forKey:
                    conversationsKey
            ),
           let loaded =
            try? JSONDecoder()
                .decode(
                    [
                        JarvisChatConversation
                    ].self,
                    from:
                        data
                ),
           !loaded.isEmpty {

            conversations =
                loaded

            if let storedID =
                defaults.string(
                    forKey:
                        activeConversationKey
                ),
               let id =
                UUID(
                    uuidString:
                        storedID
                ),
               let conversation =
                loaded.first(
                    where: {
                        $0.id == id
                    }
                ) {
                activeConversationID =
                    id

                messages =
                    conversation.messages

            } else if let first =
                loaded.first {
                activeConversationID =
                    first.id

                messages =
                    first.messages
            }

        } else {
            let legacyMessages: [JarvisChatMessage]

            if let data =
                defaults.data(
                    forKey:
                        legacyMessagesKey
                ),
               let loaded =
                try? JSONDecoder()
                    .decode(
                        [
                            JarvisChatMessage
                        ].self,
                        from:
                            data
                    ) {
                legacyMessages =
                    loaded
            } else {
                legacyMessages = []
            }

            let conversation =
                JarvisChatConversation(
                    title:
                        legacyMessages.isEmpty
                        ? "NEW CHAT"
                        : "MIGRATED CHAT",
                    messages:
                        legacyMessages
                )

            conversations = [
                conversation
            ]

            activeConversationID =
                conversation.id

            messages =
                legacyMessages
        }

        isLoadingConversation =
            false

        syncDocumentContextToCore()
        save()
    }

    private func syncDocumentContextToCore() {

        let text =
            documentText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        guard
            useDocumentContext,
            !text.isEmpty
        else {
            JarvisContextCore
                .shared
                .clearDocumentContext()
            return
        }

        JarvisContextCore
            .shared
            .setDocumentContext(
                name:
                    documentName,
                url:
                    documentPath.isEmpty
                    ? nil
                    : URL(
                        fileURLWithPath:
                            documentPath
                    ),
                text:
                    documentText
            )
    }
}
