import KitLLM
import Foundation
import ProviderLLMManager

/// Anthropic 供应商（迁移自旧 LLMProviderAnthropicPlugin）。
@MainActor
public final class AnthropicProvider: VendorLLMProvider {

    public init(apiService: VendorAPIService = VendorAPIService()) {
        super.init(
            info: LLMProviderInfo(
                id: "anthropic",
                displayName: "Anthropic",
                description: "Claude AI by Anthropic",
                defaultModel: "claude-sonnet-5-5",
                models: [
                    LLMModelInfo(id: "claude-fable-5-2", contextWindowSize: 1_000_000, supportsVision: true),
                    LLMModelInfo(id: "claude-opus-5-5", contextWindowSize: 1_000_000, supportsVision: true),
                    LLMModelInfo(id: "claude-sonnet-5-5", contextWindowSize: 1_000_000, supportsVision: true),
                    LLMModelInfo(id: "claude-haiku-5-5", contextWindowSize: 1_000_000, supportsVision: true),
                ],
                websiteURL: URL(string: "https://www.anthropic.com/")!,
                apiFormat: .anthropic,
                apiKeyStorageKey: "DevAssistant_ApiKey_Anthropic"
            ),
            apiService: apiService
        )
    }


    public override var anthropicConfiguration: AnthropicCompatibleProviderConfiguration? {
        AnthropicCompatibleProviderConfiguration(
            baseURL: "https://api.anthropic.com/v1/messages"
        )
    }
}
