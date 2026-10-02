import Foundation

enum JarvisVoiceMode: String, CaseIterable, Identifiable, Codable {
    case normal = "NORMAL"
    case silent = "SILENT"
    case textOnly = "TEXT ONLY"
    case voiceOnly = "VOICE ONLY"
    case doNotDisturb = "DO NOT DISTURB"

    var id: String { rawValue }

    var shortDescription: String {
        switch self {
        case .normal: return "Daily profile"
        case .silent: return "Quiet voice input"
        case .textOnly: return "School / keyboard"
        case .voiceOnly: return "Voice focused"
        case .doNotDisturb: return "Everything muted"
        }
    }
}

struct JarvisVoiceProfile: Codable, Equatable {
    var voiceOutputEnabled: Bool
    var microphoneEnabled: Bool

    static func defaultProfile(for mode: JarvisVoiceMode) -> JarvisVoiceProfile {
        switch mode {
        case .normal:
            return .init(voiceOutputEnabled: true, microphoneEnabled: true)
        case .silent:
            return .init(voiceOutputEnabled: false, microphoneEnabled: true)
        case .textOnly:
            return .init(voiceOutputEnabled: false, microphoneEnabled: false)
        case .voiceOnly:
            return .init(voiceOutputEnabled: true, microphoneEnabled: true)
        case .doNotDisturb:
            return .init(voiceOutputEnabled: false, microphoneEnabled: false)
        }
    }
}

@MainActor
final class JarvisSettings: ObservableObject {
    static let shared = JarvisSettings()

    private let defaults = UserDefaults.standard
    private let modeKey = "jarvis.voiceMode"
    private let profilesKey = "jarvis.voiceProfiles"
    private var isApplyingProfile = false

    @Published var voiceOutputEnabled: Bool {
        didSet {
            defaults.set(voiceOutputEnabled, forKey: "jarvis.voiceOutputEnabled")
            guard !isApplyingProfile else { return }
            updateCurrentProfileFromLiveState()
        }
    }

    @Published var microphoneEnabled: Bool {
        didSet {
            defaults.set(microphoneEnabled, forKey: "jarvis.microphoneEnabled")
            guard !isApplyingProfile else { return }
            updateCurrentProfileFromLiveState()
        }
    }

    @Published var voiceMode: JarvisVoiceMode {
        didSet {
            defaults.set(voiceMode.rawValue, forKey: modeKey)
            applyCurrentProfile()
        }
    }

    @Published private(set) var voiceProfiles: [String: JarvisVoiceProfile]

    private init() {
        let loadedProfiles =
            Self.completeProfiles(
                Self.loadProfiles(
                    defaults:
                        UserDefaults.standard,
                    key:
                        "jarvis.voiceProfiles"
                )
            )

        let savedModeRaw =
            UserDefaults.standard.string(
                forKey:
                    "jarvis.voiceMode"
            )

        let loadedMode =
            JarvisVoiceMode(
                rawValue:
                    savedModeRaw ?? ""
            ) ?? .normal

        let initialProfile =
            loadedProfiles[
                loadedMode.rawValue
            ] ?? JarvisVoiceProfile
                .defaultProfile(
                    for: loadedMode
                )

        self.voiceOutputEnabled =
            initialProfile
                .voiceOutputEnabled

        self.microphoneEnabled =
            initialProfile
                .microphoneEnabled

        self.voiceMode =
            loadedMode

        self.voiceProfiles =
            loadedProfiles

        saveProfiles()
    }

    func setMode(_ mode: JarvisVoiceMode) {
        voiceMode = mode
    }

    func profile(for mode: JarvisVoiceMode) -> JarvisVoiceProfile {
        voiceProfiles[mode.rawValue] ?? .defaultProfile(for: mode)
    }

    func setVoiceOutput(_ enabled: Bool, for mode: JarvisVoiceMode) {
        var p = profile(for: mode)
        p.voiceOutputEnabled = enabled
        save(p, for: mode)
    }

    func setMicrophone(_ enabled: Bool, for mode: JarvisVoiceMode) {
        var p = profile(for: mode)
        p.microphoneEnabled = enabled
        save(p, for: mode)
    }

    func resetProfile(_ mode: JarvisVoiceMode) {
        save(.defaultProfile(for: mode), for: mode)
    }

    private func save(_ profile: JarvisVoiceProfile, for mode: JarvisVoiceMode) {
        voiceProfiles[mode.rawValue] = profile
        saveProfiles()
        objectWillChange.send()
        if voiceMode == mode { applyCurrentProfile() }
    }

    private func applyCurrentProfile() {
        let p = profile(for: voiceMode)
        isApplyingProfile = true
        voiceOutputEnabled = p.voiceOutputEnabled
        microphoneEnabled = p.microphoneEnabled
        isApplyingProfile = false
    }

    private func updateCurrentProfileFromLiveState() {
        voiceProfiles[voiceMode.rawValue] = .init(
            voiceOutputEnabled: voiceOutputEnabled,
            microphoneEnabled: microphoneEnabled
        )
        saveProfiles()
        objectWillChange.send()
    }

    private func saveProfiles() {
        do {
            let data = try JSONEncoder().encode(voiceProfiles)
            defaults.set(data, forKey: profilesKey)
        } catch {
            print("JARVIS SETTINGS: profile save error:", error.localizedDescription)
        }
    }

    private static func loadProfiles(defaults: UserDefaults, key: String) -> [String: JarvisVoiceProfile] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        do {
            return try JSONDecoder().decode([String: JarvisVoiceProfile].self, from: data)
        } catch {
            print("JARVIS SETTINGS: profile load error:", error.localizedDescription)
            return [:]
        }
    }

    private static func completeProfiles(_ loaded: [String: JarvisVoiceProfile]) -> [String: JarvisVoiceProfile] {
        var result = loaded
        for mode in JarvisVoiceMode.allCases where result[mode.rawValue] == nil {
            result[mode.rawValue] = .defaultProfile(for: mode)
        }
        return result
    }
}
