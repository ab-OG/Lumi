import Foundation
import Testing

@testable import RoutinesPlugin

/// Catalog integrity: every key used in source exists with a full locale set,
/// en values equal their keys, zh translations are present, and count keys
/// pair up for singular/plural selection.
///
/// Mirrors the package integrity tests introduced by the English-localization
/// slices (see PluginQuickFileSearchTests for the established shape).
@Suite("Routines catalog integrity")
struct RoutinesCatalogIntegrityTests {

    private static let requiredLocales = ["en", "zh-Hans", "zh-Hant", "zh-HK", "zh-TW"]

    /// Keys referenced by the plugin's source code (kept in sync manually;
    /// a missing entry fails the suite so additions cannot drift silently).
    private static let sourceKeys: Set<String> = [
        "Routines",
        "Saved prompts that start a conversation automatically. Runs only while the app is open; missed times are skipped.",
        "New Routine",
        "Edit Routine",
        "Title",
        "Prompt",
        "Schedule",
        "Daily",
        "Interval",
        "Time",
        "Daily at %@",
        "Every %lld minute",
        "Every %lld minutes",
        "Run now",
        "Edit",
        "Delete",
        "Delete routine?",
        "This removes the routine and its run history.",
        "No routines yet",
        "Save",
        "Cancel",
        "Running",
        "Completed",
        "Failed",
        "Cancelled",
        "%lld run",
        "%lld runs",
        "Morning briefing",
    ]

    /// Locates the package's xcstrings relative to this test file (the test
    /// working directory is not reliable). Path: Tests/RoutinesPluginTests/
    /// file.swift → package root is three directories up.
    private static func loadCatalog() throws -> [String: [String: String]] {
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

    @Test("Every source key exists in the catalog with all required locales")
    func sourceKeysComplete() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.sourceKeys {
            let translations = try #require(catalog[key], "Missing catalog entry for '\(key)'")
            for locale in Self.requiredLocales {
                #expect(
                    !(translations[locale] ?? "").isEmpty,
                    "Missing \(locale) value for '\(key)'"
                )
            }
        }
    }

    @Test("English values equal their source keys (en is the source language)")
    func englishValueEqualsKey() throws {
        let catalog = try Self.loadCatalog()
        for (key, translations) in catalog {
            #expect(
                translations["en"] == key,
                "en value for '\(key)' must equal the key"
            )
        }
    }

    @Test("Count keys exist for both singular and plural forms")
    func countKeysPairUp() throws {
        let catalog = try Self.loadCatalog()
        let pairs: [(String, String)] = [
            ("%lld run", "%lld runs"),
            ("Every %lld minute", "Every %lld minutes"),
        ]
        for (singular, plural) in pairs {
            #expect(catalog[singular] != nil, "Missing singular key '\(singular)'")
            #expect(catalog[plural] != nil, "Missing plural key '\(plural)'")
        }
    }

    @Test("Format placeholders match between en and every zh locale")
    func placeholderParity() throws {
        let catalog = try Self.loadCatalog()
        for (key, translations) in catalog {
            guard let en = translations["en"] else { continue }
            let enSpecifiers = Set(Self.specifiers(in: en))
            guard !enSpecifiers.isEmpty else { continue }
            for locale in Self.requiredLocales.dropFirst() {
                let value = translations[locale] ?? ""
                #expect(
                    Set(Self.specifiers(in: value)) == enSpecifiers,
                    "Placeholder mismatch for '\(key)' in \(locale)"
                )
            }
        }
    }

    @Test("Singular and plural lookups resolve distinctly at runtime")
    func countHelperSelectsCorrectKey() {
        // The helper's contract: count == 1 selects the singular key, any
        // other count selects the plural key.
        #expect(
            pluginLocalization.count("%lld run", "%lld runs", for: 1)
                == pluginLocalization.string("%lld run")
        )
        #expect(
            pluginLocalization.count("%lld run", "%lld runs", for: 2)
                == pluginLocalization.string("%lld runs")
        )
    }

    @Test("Explicit English locale lookup returns the English key text")
    func explicitEnglishLookup() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.sourceKeys {
            let resolved = pluginLocalization.string(key, locale: Locale(identifier: "en"))
            #expect(resolved == key, "Explicit en lookup for '\(key)' must return the key")
        }
    }

    @Test("Explicit zh-Hans lookup matches the catalog translation")
    func explicitChineseLookup() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.sourceKeys {
            let expected = try #require(catalog[key]?["zh-Hans"], "Missing zh-Hans for '\(key)'")
            let resolved = pluginLocalization.string(key, locale: Locale(identifier: "zh-Hans"))
            #expect(resolved == expected)
        }
    }

    private static func specifiers(in value: String) -> [String] {
        var result: [String] = []
        var index = value.startIndex
        while let percent = value[index...].firstIndex(of: "%") {
            let next = value.index(after: percent)
            guard next < value.endIndex else { break }
            result.append(String(value[percent...next]))
            index = value.index(after: next)
        }
        return result
    }
}
