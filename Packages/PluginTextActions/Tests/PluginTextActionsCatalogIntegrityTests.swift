import Foundation
import Testing

@Suite("PluginTextActions catalog completeness")
struct PluginTextActionsCatalogIntegrityTests {
    private static let languages = ["en", "zh-Hans", "zh-Hant", "zh-HK", "zh-TW"]

    private static let migratedKeys = [
        "Copied",
        "Copy",
        "Copy Translation",
        "Enable selected-text actions",
        "No translation provider is configured.",
        "Retry",
        "Search",
        "Translate",
        "Translating…",
        "Translation",
        "Translation Failed",
    ]

    @Test("Visible keys have explicit English and all supported Chinese locales")
    func migratedKeysAreComplete() throws {
        let catalog = try Self.loadCatalog()
        let chinese = CharacterSet(charactersIn: "\u{4E00}"..."\u{9FFF}")

        for key in Self.migratedKeys {
            let localizations = try #require(catalog[key], "Missing catalog entry: \(key)")
            #expect(localizations["en"] == key)
            #expect(localizations["en"]?.rangeOfCharacter(from: chinese) == nil)
            for language in Self.languages {
                #expect(
                    localizations[language]?.isEmpty == false,
                    "Missing \(language) translation for \(key)"
                )
            }
        }
    }

    @Test("Existing Simplified Chinese wording is preserved")
    func simplifiedChineseIsPreserved() throws {
        let catalog = try Self.loadCatalog()
        let expected = [
            "Copied": "已复制",
            "Copy": "复制",
            "Copy Translation": "复制译文",
            "Enable selected-text actions": "启用选中文本操作",
            "No translation provider is configured.": "尚未配置翻译模型，请先在模型设置中选择要使用的模型。",
            "Retry": "重试",
            "Search": "搜索",
            "Translate": "翻译",
            "Translating…": "翻译中…",
            "Translation": "译文",
            "Translation Failed": "翻译失败",
        ]

        for (key, value) in expected {
            #expect(catalog[key]?["zh-Hans"] == value, "Changed zh-Hans wording for \(key)")
        }
    }

    private static func loadCatalog() throws -> [String: [String: String]] {
        var packageDirectory = URL(fileURLWithPath: #filePath)
        packageDirectory.deleteLastPathComponent() // Tests
        packageDirectory.deleteLastPathComponent() // package root
        let catalogURL = packageDirectory
            .appendingPathComponent("Resources")
            .appendingPathComponent("Localizable.xcstrings")
        let data = try Data(contentsOf: catalogURL)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: Any])

        var result: [String: [String: String]] = [:]
        for (key, rawEntry) in strings {
            guard let entry = rawEntry as? [String: Any],
                  let rawLocalizations = entry["localizations"] as? [String: Any] else {
                continue
            }
            var localizations: [String: String] = [:]
            for (language, rawLocalization) in rawLocalizations {
                guard let localization = rawLocalization as? [String: Any],
                      let stringUnit = localization["stringUnit"] as? [String: Any],
                      let value = stringUnit["value"] as? String else {
                    continue
                }
                localizations[language] = value
            }
            result[key] = localizations
        }
        return result
    }
}
