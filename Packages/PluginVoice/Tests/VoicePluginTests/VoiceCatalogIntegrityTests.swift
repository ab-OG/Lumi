import Foundation
import Testing

@testable import VoicePlugin

/// Catalog integrity for the voice plugin: full locale coverage, en ≡ key,
/// and explicit-locale runtime lookups. Mirrors RoutinesCatalogIntegrityTests.
@Suite("Voice catalog integrity")
struct VoiceCatalogIntegrityTests {

    private static let requiredLocales = ["en", "zh-Hans", "zh-Hant", "zh-HK", "zh-TW"]

    private static let sourceKeys: Set<String> = [
        "Voice",
        "Dictate into the composer with on-device speech recognition.",
        "Dictation",
        "Start dictation",
        "Stop dictation",
        "Dictate into the composer",
        "Add a microphone button that writes speech into the composer.",
        "Allow network recognition as a fallback",
        "Off by default: when a language lacks on-device recognition, dictation stays unavailable instead of sending audio to Apple servers.",
    ]

    private static func loadCatalog() throws -> [String: [String: String]] {
        // Tests/VoicePluginTests/file.swift → package root is three up.
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let catalogURL = packageRoot
            .appendingPathComponent("Resources")
            .appendingPathComponent("Localizable.xcstrings")
        let data = try Data(contentsOf: catalogURL)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: Any])
        var result: [String: [String: String]] = [:]
        for (key, value) in strings {
            let localizations = (value as? [String: Any])?["localizations"] as? [String: Any] ?? [:]
            var translations: [String: String] = [:]
            for (language, unit) in localizations {
                guard let unit = unit as? [String: Any],
                      let stringUnit = unit["stringUnit"] as? [String: Any],
                      let text = stringUnit["value"] as? String else { continue }
                translations[language] = text
            }
            result[key] = translations
        }
        return result
    }

    @Test("Every source key exists with all required locales")
    func sourceKeysComplete() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.sourceKeys {
            let translations = try #require(catalog[key], "Missing catalog entry for '\(key)'")
            for locale in Self.requiredLocales {
                #expect(!(translations[locale] ?? "").isEmpty, "Missing \(locale) for '\(key)'")
            }
        }
    }

    @Test("English values equal their source keys")
    func englishEqualsKey() throws {
        let catalog = try Self.loadCatalog()
        for (key, translations) in catalog {
            #expect(translations["en"] == key, "en value for '\(key)' must equal the key")
        }
    }

    @Test("Explicit en lookup returns the key; explicit zh-Hans matches the catalog")
    func explicitLocaleLookups() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.sourceKeys {
            #expect(pluginLocalization.string(key, locale: Locale(identifier: "en")) == key)
            let expected = try #require(catalog[key]?["zh-Hans"])
            #expect(pluginLocalization.string(key, locale: Locale(identifier: "zh-Hans")) == expected)
        }
    }
}

@Suite("VoiceSettingsStore")
struct VoiceSettingsStoreTests {

    private func makeStore() -> (VoiceSettingsStore, URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("voice-tests-\(UUID().uuidString)", isDirectory: true)
        return (VoiceSettingsStore.inDirectory(directory), directory)
    }

    @Test("Missing file yields defaults")
    func defaultsOnMissingFile() {
        let (store, _) = makeStore()
        #expect(store.load() == .default)
        #expect(VoiceSettings.default.allowNetworkFallback == false)
    }

    @Test("Settings round-trip")
    func roundTrip() {
        let (store, _) = makeStore()
        var settings = VoiceSettings.default
        settings.isDictationEnabled = false
        settings.allowNetworkFallback = true
        store.save(settings)
        #expect(store.load() == settings)
    }
}
