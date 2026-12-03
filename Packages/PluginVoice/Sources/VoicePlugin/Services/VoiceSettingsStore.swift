import Foundation

/// Voice feature settings, persisted as JSON in the plugin data directory.
struct VoiceSettings: Equatable, Codable {
    /// Master switch for the dictation bar button.
    var isDictationEnabled: Bool
    /// Allow Apple's server-backed recognizer when on-device recognition is
    /// unavailable for the language. Off by default: nothing leaves the Mac.
    var allowNetworkFallback: Bool

    static let `default` = VoiceSettings(
        isDictationEnabled: true,
        allowNetworkFallback: false
    )
}

/// JSON-file persistence for voice settings.
struct VoiceSettingsStore {
    private let settingsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(settingsURL: URL) {
        self.settingsURL = settingsURL
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder
        self.decoder = JSONDecoder()
    }

    static func inDirectory(_ directory: URL) -> VoiceSettingsStore {
        VoiceSettingsStore(settingsURL: directory.appendingPathComponent("voice-settings.json"))
    }

    func load() -> VoiceSettings {
        guard FileManager.default.fileExists(atPath: settingsURL.path),
              let data = try? Data(contentsOf: settingsURL),
              let settings = try? decoder.decode(VoiceSettings.self, from: data) else {
            return .default
        }
        return settings
    }

    func save(_ settings: VoiceSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        let directory = settingsURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try? data.write(to: settingsURL, options: .atomic)
    }
}
