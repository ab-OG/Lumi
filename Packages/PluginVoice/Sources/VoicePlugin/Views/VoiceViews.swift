import ProviderChatSection
import SwiftUI

/// Push-to-talk button in the conversation action bar.
///
/// Tap once to start dictating, tap again to stop. While listening, the
/// button shows a live state and transcripts stream into the composer draft;
/// the user's own text is preserved.
struct DictationBarButton: View {
    let controller: VoiceDictationController
    let isEnabled: Bool
    let draftProvider: () -> String
    let draftSetter: (String) -> Void

    @State private var isListening = false

    var body: some View {
        Button {
            toggle()
        } label: {
            Label(
                isListening
                    ? pluginLocalization.string("Stop dictation")
                    : pluginLocalization.string("Start dictation"),
                systemImage: isListening ? "mic.fill" : "mic"
            )
        }
        .disabled(!isEnabled)
        .symbolVariant(.none)
        .help(isListening
            ? pluginLocalization.string("Stop dictation")
            : pluginLocalization.string("Dictate into the composer"))
    }

    private func toggle() {
        if isListening {
            controller.stopListening()
            isListening = false
        } else {
            Task {
                guard await controller.startListening() else { return }
                isListening = true
                controller.onTranscript = { [draftProvider, draftSetter] update in
                    draftSetter(controller.apply(update: update, to: draftProvider()))
                }
            }
        }
    }
}

/// Settings pane for the voice plugin.
struct VoiceSettingsView: View {
    let plugin: VoicePlugin?
    @State private var dictationEnabled: Bool
    @State private var networkFallback: Bool

    init(plugin: VoicePlugin?) {
        self.plugin = plugin
        _dictationEnabled = State(initialValue: plugin?.settings.isDictationEnabled ?? true)
        _networkFallback = State(initialValue: plugin?.settings.allowNetworkFallback ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: pluginLocalization.string("Voice"))
                .font(.headline)

            Toggle(isOn: Binding(
                get: { dictationEnabled },
                set: {
                    dictationEnabled = $0
                    plugin?.setDictationEnabled($0)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: pluginLocalization.string("Dictation"))
                    Text(verbatim: pluginLocalization.string(
                        "Add a microphone button that writes speech into the composer."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)

            Toggle(isOn: Binding(
                get: { networkFallback },
                set: {
                    networkFallback = $0
                    plugin?.setNetworkFallback($0)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: pluginLocalization.string("Allow network recognition as a fallback"))
                    Text(verbatim: pluginLocalization.string(
                        "Off by default: when a language lacks on-device recognition, dictation stays unavailable instead of sending audio to Apple servers."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)

            if let message = plugin?.lastErrorMessage, !message.isEmpty {
                Text(verbatim: message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Spacer()
        }
        .padding(16)
    }
}
