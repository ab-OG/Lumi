import Foundation

/// Push-to-talk state machine for dictation.
///
/// The controller owns session state only — it never stores the composer's
/// draft. The owner (the plugin) sets `onTranscript` to write streaming
/// transcripts into the composer and uses `apply(update:to:)` for the
/// draft bookkeeping, so the state machine stays testable without a
/// microphone or UI.
@MainActor
final class VoiceDictationController {
    enum State: Equatable {
        case idle
        case listening
    }

    private(set) var state: State = .idle
    /// Characters at the tail of the draft that dictation currently owns.
    private(set) var dictatedLength: Int = 0
    /// Called when the engine reports an error; the owner surfaces it.
    var onError: ((String) -> Void)?

    private let transcriber: any DictationTranscribing

    init(transcriber: any DictationTranscribing) {
        self.transcriber = transcriber
    }

    /// Starts dictation. Returns false when already listening or when the
    /// engine failed to start (the error is passed to `onError`).
    func startListening() async -> Bool {
        guard state == .idle else { return false }
        dictatedLength = 0
        do {
            try await transcriber.start { [weak self] update in
                guard let self else { return }
                self.onTranscript?(update)
            }
            state = .listening
            return true
        } catch {
            onError?(error.localizedDescription)
            state = .idle
            return false
        }
    }

    /// Stops the active session.
    func stopListening() {
        guard state == .listening else { return }
        transcriber.stop()
        state = .idle
        dictatedLength = 0
    }

    /// Streaming hook set by the owner. Receives every engine update while
    /// listening; use `apply(update:to:)` to fold it into the draft.
    var onTranscript: ((DictationUpdate) -> Void)?

    /// Applies a transcript update to `draft`, returning the new draft.
    /// Partial results replace only the previously dictated span, so the
    /// user's own text is preserved.
    func apply(update: DictationUpdate, to draft: String) -> String {
        switch update {
        case .transcript(let text, let isFinal):
            let result = DictationTextAppender.replaceDictated(
                text,
                in: draft,
                dictatedRangeLength: dictatedLength
            )
            // A final transcript ends the utterance: its text becomes part
            // of the user's own draft, and the next utterance appends fresh.
            dictatedLength = isFinal ? 0 : result.dictatedLength
            return result.draft
        case .failed:
            onError?("Dictation failed.")
            return draft
        }
    }
}
