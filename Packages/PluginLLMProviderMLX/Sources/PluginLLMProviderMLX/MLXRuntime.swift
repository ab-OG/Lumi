import Foundation
import KitLLM
import LumiLoggingKit
import MLX
import MLXLLM
import os
@preconcurrency import MLXLMCommon

@MainActor
final class MLXRuntime {
    static let shared = MLXRuntime()

    private static let logger = Logger(subsystem: "com.coffic.lumi.plugin.llm-provider.mlx", category: "MLXRuntime")

    /// MLX 的 Metal 缓冲区缓存上限。默认无上限，长会话会把统一内存越占越多，
    /// 在 16GB 机型上直接推高内存压力与 swap；限制后缓存仍可复用但总量有界。
    private static let memoryCacheLimitBytes = 256 * 1024 * 1024

    private var modelContainer: ModelContainer?
    private var currentModelID: String?

    func configure(rootDirectory: URL) {
        MLXModelPaths.configure(rootDirectory: rootDirectory)
        MLXDownloadManager.shared.configure(rootDirectory: rootDirectory)
    }

    func unload() {
        modelContainer = nil
        currentModelID = nil
        MLX.Memory.clearCache()
    }

    func generate(
        request: LLMRequest,
        modelID: String,
        onChunk: @escaping @Sendable (LLMStreamChunk) async -> Void
    ) async throws -> LLMResponse {
        guard isAppleSilicon else { throw MLXProviderError.unsupportedPlatform }
        try await ensureModelDownloaded(modelID)
        if currentModelID != modelID {
            modelContainer = nil
            MLX.Memory.clearCache()
            MLX.Memory.cacheLimit = Self.memoryCacheLimitBytes
            let directory = MLXModelPaths.modelDirectory(for: modelID)
            do {
                // mlx-swift-lm 3.x 要求显式提供 TokenizerLoader（权重下载由 Lumi 自行管理，
                // 因此只需从本地目录加载权重与 tokenizer）。
                let tokenizerLoader: any TokenizerLoader = MLXTokenizerLoader()
                modelContainer = try await loadModelContainer(from: directory, using: tokenizerLoader)
            } catch {
                throw MLXProviderError.loadFailed(error.localizedDescription)
            }
            currentModelID = modelID
        }
        guard let container = modelContainer else { throw MLXProviderError.loadFailed(pluginLocalization.string("Model container is not ready")) }

        let lastUserImages = request.messages.last(where: { $0.role == .user })?.images ?? []
        let imageURLs = try lastUserImages.enumerated().map { index, image in
            let ext = image.mimeType.lowercased().contains("png") ? "png" : "jpg"
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("lumi-mlx-\(UUID().uuidString)-\(index)")
                .appendingPathExtension(ext)
            try image.data.write(to: url, options: .atomic)
            return url
        }
        defer { imageURLs.forEach { try? FileManager.default.removeItem(at: $0) } }

        let lastUserMessageIndex = request.messages.lastIndex(where: { $0.role == .user })
        let messages = request.messages.enumerated().compactMap { index, message -> Chat.Message? in
            switch message.role {
            case .system: return .system(message.content)
            case .user:
                let images = index == lastUserMessageIndex ? imageURLs.map { UserInput.Image.url($0) } : []
                return images.isEmpty ? .user(message.content) : .user(message.content, images: images)
            case .assistant: return .assistant(message.content)
            default: return nil
            }
        }
        guard !messages.isEmpty else { throw MLXProviderError.emptyPrompt }
        let input = UserInput(chat: messages, tools: mlxTools(from: request.tools))
        do {
            // 每轮生成结束后释放 MLX 内部缓冲区缓存与临时 KV 显存，
            // 让统一内存回到系统（对 16GB 机型尤其重要）。
            defer {
                Self.logger.debug(
                    "MLX generation finished: active=\(MLX.Memory.activeMemory / 1024 / 1024)MB peak=\(MLX.Memory.peakMemory / 1024 / 1024)MB"
                )
                MLX.Memory.clearCache()
            }
            let prepared = try await container.prepare(input: input)
            let stream = try await container.generate(input: prepared, parameters: GenerateParameters(temperature: 0.7))

            var content = ""
            var toolCalls: [LLMToolCall] = []
            for await result in stream {
                try Task.checkCancellation()
                if let text = result.chunk {
                    content += text
                    await onChunk(LLMStreamChunk(content: text, eventTitle: pluginLocalization.string("Generating")))
                }
                if let toolCall = result.toolCall {
                    let arguments = (try? JSONSerialization.data(withJSONObject: toolCall.function.arguments.mapValues { $0.anyValue }))
                        .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
                    let call = LLMToolCall(id: UUID().uuidString, name: toolCall.function.name, arguments: arguments)
                    toolCalls.append(call)
                    await onChunk(LLMStreamChunk(eventTitle: pluginLocalization.string("Tool call"), toolCalls: [call]))
                }
            }
            await onChunk(LLMStreamChunk(isDone: true, eventTitle: pluginLocalization.string("Finished")))
            return LLMResponse(content: content, model: modelID, toolCalls: toolCalls.isEmpty ? nil : toolCalls)
        } catch {
            throw error
        }
    }

    private func mlxTools(from tools: [LLMFunctionSchema]?) -> [[String: Sendable]]? {
        guard let tools, !tools.isEmpty else { return nil }
        return tools.map { tool in
            [
                "type": "function",
                "function": [
                    "name": tool.name,
                    "description": tool.description,
                    "parameters": sendableJSON(tool.parameters),
                ],
            ]
        }
    }

    private func sendableJSON(_ value: Any) -> any Sendable {
        switch value {
        case let value as String: return value
        case let value as Bool: return value
        case let value as Int: return value
        case let value as Double: return value
        case let value as [Any]: return value.map(sendableJSON)
        case let value as [String: Any]: return value.mapValues(sendableJSON)
        default: return String(describing: value)
        }
    }

    private func ensureModelDownloaded(_ modelID: String) async throws {
        let directory = MLXModelPaths.modelDirectory(for: modelID)
        if MLXModelDownloader.isComplete(directory: directory) {
            return
        }
        await MLXDownloadManager.shared.download(modelID: modelID)
        guard MLXModelDownloader.isComplete(directory: MLXModelPaths.modelDirectory(for: modelID)) else {
            throw MLXProviderError.downloadFailed(pluginLocalization.string("Model download did not complete"))
        }
    }

    private var isAppleSilicon: Bool {
        #if arch(arm64)
        true
        #else
        false
        #endif
    }
}
