import Foundation
import Testing
@testable import PluginLLMProviderMLX

/// PluginLLMProviderMLX 目录完整性契约：用户可见文案以英文为源 key，
/// 目录中五种语言齐全、en ≡ key、占位符各语言一致、中文值保留。
@Suite("PluginLLMProviderMLX catalog integrity")
struct MLXCatalogIntegrityTests {
    private static let requiredLanguages = ["en", "zh-Hans", "zh-Hant", "zh-HK", "zh-TW"]

    private static let migratedKeys: [String] = [
        "MLX is only supported on Apple Silicon Macs",
        "Message content is empty",
        "MLX model is not registered: %@",
        "Invalid Hugging Face model ID: %@",
        "MLX model download failed: %@",
        "MLX model failed to load: %@",
        "MLX local provider",
        "Download and run MLX local models on Apple Silicon.",
        "MLX local models on Apple Silicon",
        "Model container is not ready",
        "Generating",
        "Tool call",
        "Finished",
        "Model download did not complete",
        "Invalid model ID: %@",
        "Could not read the Hugging Face model file list",
        "Hugging Face request failed (HTTP %lld)",
        "The model has no downloadable files",
        "The model is missing configuration files required by MLX",
        "Model file did not download completely: %@",
    ]

    @Test("迁移 key 以英文为源且五种语言齐全")
    func migratedKeysAreEnglishSourcedAndComplete() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.migratedKeys {
            let entry = try #require(catalog[key], "「\(key)」未进入 xcstrings，但源码已使用")
            #expect(entry.localizations["en"] == key, "「\(key)」en 值应与 key 一致")
            let missing = Self.requiredLanguages.filter { entry.localizations[$0] == nil }
            #expect(missing.isEmpty, "「\(key)」缺少语言：\(missing.sorted().joined(separator: ", "))")
            let chinese = CharacterSet(charactersIn: "\u{4E00}"..."\u{9FFF}")
            #expect(entry.localizations["en"]!.rangeOfCharacter(from: chinese) == nil, "「\(key)」en 值不应包含中文")
        }
    }

    @Test("占位符数量各语言与 en 一致")
    func placeholderParity() throws {
        let catalog = try Self.loadCatalog()
        for key in Self.migratedKeys {
            let entry = try #require(catalog[key])
            let en = try #require(entry.localizations["en"])
            let expected = en.components(separatedBy: "%").count - 1
            for language in Self.requiredLanguages.dropFirst() {
                let value = try #require(entry.localizations[language], "\(key) 缺少 \(language)")
                #expect(
                    value.components(separatedBy: "%").count - 1 == expected,
                    "「\(key)」占位符数量与 en 不一致（\(language)）"
                )
            }
        }
    }

    @Test("目录 key 全部为英文（不含中文字符）")
    func catalogKeysAreEnglish() throws {
        let catalog = try Self.loadCatalog()
        let chinese = CharacterSet(charactersIn: "\u{4E00}"..."\u{9FFF}")
        for key in catalog.keys {
            #expect(key.rangeOfCharacter(from: chinese) == nil, "目录 key 含中文：\(key)")
        }
    }

    @Test("运行时英文解析输出与源 key 一致")
    func runtimeEnglishResolution() {
        for key in Self.migratedKeys {
            #expect(pluginLocalization.string(key) == key, "「\(key)」运行时英文解析应与 key 一致")
        }
    }

    private struct CatalogEntry {
        var localizations: [String: String]
    }

    private static func loadCatalog() throws -> [String: CatalogEntry] {
        let url = try #require(Self.catalogURL(), "找不到本包的 xcstrings 资源文件")
        let data = try Data(contentsOf: url)
        let value = try JSONSerialization.jsonObject(with: data)
        let root = try #require(value as? [String: Any], "xcstrings 根节点不是 JSON 对象")
        let strings = try #require(root["strings"] as? [String: Any], "xcstrings 缺少 strings 节点")

        var result: [String: CatalogEntry] = [:]
        for (key, value) in strings {
            guard let node = value as? [String: Any] else {
                result[key] = CatalogEntry(localizations: [:])
                continue
            }
            let raw = (node["localizations"] as? [String: Any]) ?? [:]
            var localizations: [String: String] = [:]
            for (language, unit) in raw {
                guard let unit = unit as? [String: Any],
                      let stringUnit = unit["stringUnit"] as? [String: Any],
                      let text = stringUnit["value"] as? String else { continue }
                localizations[language] = text
            }
            result[key] = CatalogEntry(localizations: localizations)
        }
        return result
    }

    private static func catalogURL() -> URL? {
        var directory = URL(fileURLWithPath: #filePath)
        // Tests/<Target>/<file> → 包根
        for _ in 0..<3 {
            directory.deleteLastPathComponent()
        }
        let url = directory
            .appendingPathComponent("Sources/PluginLLMProviderMLX/Resources")
            .appendingPathComponent("Localizable.xcstrings")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
