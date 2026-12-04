import Foundation

enum MLXProviderError: LocalizedError {
    case unsupportedPlatform
    case emptyPrompt
    case modelNotAvailable(String)
    case invalidModelID(String)
    case downloadFailed(String)
    case loadFailed(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedPlatform: return pluginLocalization.string("MLX is only supported on Apple Silicon Macs")
        case .emptyPrompt: return pluginLocalization.string("Message content is empty")
        case .modelNotAvailable(let model): return String(format: pluginLocalization.string("MLX model is not registered: %@"), model)
        case .invalidModelID(let model): return String(format: pluginLocalization.string("Invalid Hugging Face model ID: %@"), model)
        case .downloadFailed(let detail): return String(format: pluginLocalization.string("MLX model download failed: %@"), detail)
        case .loadFailed(let detail): return String(format: pluginLocalization.string("MLX model failed to load: %@"), detail)
        }
    }
}
