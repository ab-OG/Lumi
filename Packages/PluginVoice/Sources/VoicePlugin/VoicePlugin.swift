import KernelCore
import LumiLoggingKit
import os
import ProviderChatSection
import ProviderConversationInput
import ProviderSettingView
import ProviderStorage
import SwiftUI

/// Voice features: push-to-talk dictation into the composer, with on-device
/// speech recognition preferred so audio never leaves the Mac.
@MainActor
public final class VoicePlugin: SuperPlugin, SuperLog {
    nonisolated static let logger = Logger(subsystem: "com.coffic.lumi.plugin.voice", category: "Voice")
    public let id = "com.coffic.lumi.plugin.voice"
    public let order = 93
    public let metadata = PluginMetadata(
        id: "com.coffic.lumi.plugin.voice",
        name: "Voice",
        description: "Dictate into the composer with on-device speech recognition.",
        category: .chat,
        stage: .preview,
        policy: .alwaysOn
    )

    private var settingsStore: VoiceSettingsStore?
    private(set) var settings: VoiceSettings = .default
    private var controller: VoiceDictationController?
    private var input: (any ConversationInputProviding)?

    public init() {}

    public func onBoot(kernel: KernelCoreContainer) throws {
        guard let storage = kernel.resolveProvider((any StorageProviding).self) else {
            Self.logger.error("\(Self.t) Storage service not available")
            return
        }
        settingsStore = VoiceSettingsStore.inDirectory(storage.pluginDataDirectory(for: id))
        settings = settingsStore?.load() ?? .default

        guard let conversationInput = kernel.resolveProvider((any ConversationInputProviding).self) else {
            Self.logger.error("\(Self.t) ConversationInputProviding not found; dictation disabled")
            return
        }
        input = conversationInput

        let controller = VoiceDictationController(transcriber: OnDeviceDictationTranscriber(
            allowNetworkFallback: settings.allowNetworkFallback
        ))
        controller.onError = { [weak self] message in
            self?.lastErrorMessage = message
            Self.logger.error("\(Self.t) \(message, privacy: .public)")
        }
        self.controller = controller

        kernel.resolveProvider((any ChatSectionProviding).self)?.addBarItems([
            ChatSectionBarItem(
                id: "\(id).dictation-button",
                placement: .actionLeading
            ) { [weak self] in
                DictationBarButton(
                    controller: controller,
                    isEnabled: self?.settings.isDictationEnabled ?? false,
                    draftProvider: { conversationInput.text },
                    draftSetter: { conversationInput.text = $0 }
                )
            }
        ])

        kernel.resolveProvider((any SettingViewProviding).self)?.addEntries([
            SettingEntryItem(
                id: "\(id).settings",
                title: metadata.name,
                systemImage: "waveform",
                order: order
            ) { [weak self] in
                VoiceSettingsView(plugin: self)
            }
        ])
    }

    public func onShutdown(kernel: KernelCoreContainer) throws {
        controller?.stopListening()
        controller = nil
        input = nil
        settingsStore = nil
    }

    /// Last engine error, surfaced in the settings pane.
    @Published private(set) var lastErrorMessage: String?

    func setDictationEnabled(_ enabled: Bool) {
        settings.isDictationEnabled = enabled
        if !enabled { controller?.stopListening() }
        settingsStore?.save(settings)
    }

    func setNetworkFallback(_ enabled: Bool) {
        settings.allowNetworkFallback = enabled
        settingsStore?.save(settings)
        // Recreate the controller so the next session picks up the policy.
        controller = VoiceDictationController(transcriber: OnDeviceDictationTranscriber(
            allowNetworkFallback: enabled
        ))
        controller?.onError = { [weak self] message in
            self?.lastErrorMessage = message
        }
    }
}
