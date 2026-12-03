import AVFoundation
import Foundation
import Speech

/// Real dictation engine: on-device `SFSpeechRecognizer` over an
/// `AVAudioEngine` microphone tap.
///
/// Privacy posture (documented behavior): the recognizer is configured with
/// `requiresOnDeviceRecognition = true` whenever the device supports it, so
/// audio does not leave the Mac. If on-device recognition is unavailable the
/// session reports `.onDeviceUnavailable` and dictation stays off unless the
/// user explicitly enables the network fallback in settings.
@MainActor
final class OnDeviceDictationTranscriber: DictationTranscribing {
    private let localeIdentifier: String
    private let allowNetworkFallback: Bool

    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?

    init(localeIdentifier: String = Locale.current.identifier, allowNetworkFallback: Bool = false) {
        self.localeIdentifier = localeIdentifier
        self.allowNetworkFallback = allowNetworkFallback
    }

    func start(resultHandler: @escaping @MainActor (DictationUpdate) -> Void) async throws {
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard status == .authorized else {
            throw DictationError.permissionDenied
        }
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier))
            ?? SFSpeechRecognizer()
        guard let recognizer, recognizer.isAvailable else {
            throw DictationError.recognizerUnavailable
        }
        if !allowNetworkFallback && !recognizer.supportsOnDeviceRecognition {
            throw DictationError.onDeviceUnavailable
        }

        let audioEngine = AVAudioEngine()
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: recordingFormat
        ) { [weak request] buffer, _ in
            request?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        self.audioEngine = audioEngine
        self.recognizer = recognizer
        self.recognitionRequest = request

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                if let result {
                    let isFinal = result.isFinal
                    resultHandler(.transcript(result.bestTranscription.formattedString, isFinal: isFinal))
                }
                if error != nil {
                    resultHandler(.failed)
                    self?.stopAudioCapture()
                }
            }
        }
    }

    func stop() {
        recognitionRequest?.endAudio()
        recognitionTask?.finish()
        stopAudioCapture()
    }

    private func stopAudioCapture() {
        if let audioEngine, audioEngine.isRunning {
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
        }
        audioEngine = nil
        recognitionRequest = nil
        recognitionTask = nil
    }
}

/// Streaming update from the transcription engine.
enum DictationUpdate {
    /// Latest transcript; `isFinal` marks end of an utterance segment.
    case transcript(String, isFinal: Bool)
    case failed
}

/// Engine contract so the controller state machine is testable without
/// a microphone.
@MainActor
protocol DictationTranscribing: AnyObject {
    func start(resultHandler: @escaping @MainActor (DictationUpdate) -> Void) async throws
    func stop()
}

enum DictationError: LocalizedError {
    case recognizerUnavailable
    case onDeviceUnavailable
    case permissionDenied
    case notListening

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "Speech recognition is not available for this language."
        case .onDeviceUnavailable:
            return "On-device speech recognition is not available for this language."
        case .permissionDenied:
            return "Microphone or speech recognition access was denied."
        case .notListening:
            return "Dictation is not active."
        }
    }
}
