import Foundation

public enum MLXDownloadStatus: Equatable, Sendable {
    case idle
    case downloading
    case paused
    case completed
    case failed(String)
}

public struct MLXDownloadProgress: Equatable, Sendable {
    public var fractionCompleted: Double = 0
    public var completedFiles: Int = 0
    public var totalFiles: Int = 0
    public var downloadedBytes: Int64 = 0
    public var totalBytes: Int64 = 0
    public var speed: Double?

    public var percentLabel: String { "\(Int(fractionCompleted * 100))%" }

    public var speedLabel: String {
        guard let speed, speed > 0 else { return "" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return "\(formatter.string(fromByteCount: Int64(speed)))/s"
    }
}

struct MLXHFFileEntry: Decodable, Sendable, Equatable {
    let type: String
    let path: String
    let size: Int64?
}

enum MLXDownloadError: LocalizedError {
    case invalidModelID(String)
    case invalidResponse
    case httpError(Int)
    case noFilesAvailable
    case missingRequiredFiles
    case incompleteFile(String)

    var errorDescription: String? {
        switch self {
        case .invalidModelID(let id): return String(format: pluginLocalization.string("Invalid model ID: %@"), id)
        case .invalidResponse: return pluginLocalization.string("Could not read the Hugging Face model file list")
        case .httpError(let code): return String(format: pluginLocalization.string("Hugging Face request failed (HTTP %lld)"), code)
        case .noFilesAvailable: return pluginLocalization.string("The model has no downloadable files")
        case .missingRequiredFiles: return pluginLocalization.string("The model is missing configuration files required by MLX")
        case .incompleteFile(let path): return String(format: pluginLocalization.string("Model file did not download completely: %@"), path)
        }
    }
}
