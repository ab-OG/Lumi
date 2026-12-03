import Foundation
import Testing

@testable import VoicePlugin

@Suite("DictationTextAppender")
struct DictationTextAppenderTests {

    @Test("Appends to an empty draft without a separator")
    func emptyDraft() {
        #expect(DictationTextAppender.append("Hello world", to: "") == "Hello world")
    }

    @Test("Latin text gets a single space at the boundary")
    func latinBoundary() {
        #expect(DictationTextAppender.append("world", to: "Hello") == "Hello world")
    }

    @Test("Chinese text joins without a space")
    func cjkBoundary() {
        #expect(DictationTextAppender.append("今天天气", to: "你好") == "你好今天天气")
    }

    @Test("CJK-to-Latin boundary takes a space (standard Chinese typography)")
    func mixedBoundary() {
        #expect(DictationTextAppender.append("hello", to: "你好") == "你好 hello")
    }

    @Test("Empty addition returns the draft unchanged")
    func emptyAddition() {
        #expect(DictationTextAppender.append("   ", to: "Draft") == "Draft")
    }
}

@Suite("Partial replacement")
struct PartialReplacementTests {

    @MainActor
    @Test("Partial results replace only the dictated span")
    func partialReplacesSpan() {
        let controller = VoiceDictationController(transcriber: MockTranscriber())
        var draft = "User text."
        draft = controller.apply(update: .transcript("hello", isFinal: false), to: draft)
        #expect(draft == "User text. hello")
        draft = controller.apply(update: .transcript("hello there", isFinal: false), to: draft)
        #expect(draft == "User text. hello there")
        // The user's own head text survived both updates.
        #expect(draft.hasPrefix("User text."))
    }

    @MainActor
    @Test("Final result lands in place and resets the dictated span")
    func finalResetsSpan() {
        let controller = VoiceDictationController(transcriber: MockTranscriber())
        var draft = "Draft"
        draft = controller.apply(update: .transcript("voice part", isFinal: true), to: draft)
        #expect(draft == "Draft voice part")
        // After final, a new utterance starts fresh (still appends cleanly).
        draft = controller.apply(update: .transcript("more", isFinal: true), to: draft)
        #expect(draft == "Draft voice part more")
    }

    @MainActor
    @Test("Failure update leaves the draft untouched and reports an error")
    func failureKeepsDraft() {
        var reported: String?
        let controller = VoiceDictationController(transcriber: MockTranscriber())
        controller.onError = { reported = $0 }
        let draft = "Keep me"
        let result = controller.apply(update: .failed, to: draft)
        #expect(result == draft)
        #expect(reported != nil)
    }
}

@Suite("VoiceDictationController state")
struct VoiceDictationControllerStateTests {

    @MainActor
    @Test("Start and stop transition the state machine")
    func startStop() async {
        let mock = MockTranscriber()
        let controller = VoiceDictationController(transcriber: mock)
        #expect(controller.state == .idle)
        let started = await controller.startListening()
        #expect(started)
        #expect(controller.state == .listening)
        controller.stopListening()
        #expect(controller.state == .idle)
        #expect(mock.stopCallCount == 1)
    }

    @MainActor
    @Test("Starting twice is a no-op")
    func doubleStart() async {
        let controller = VoiceDictationController(transcriber: MockTranscriber())
        let firstStart = await controller.startListening()
        #expect(firstStart)
        let secondStart = await controller.startListening()
        #expect(!secondStart)
        #expect(controller.state == .listening)
    }

    @MainActor
    @Test("Engine failure surfaces an error and stays idle")
    func engineFailure() async {
        let mock = MockTranscriber()
        mock.startError = "no engine"
        var reported: String?
        let controller = VoiceDictationController(transcriber: mock)
        controller.onError = { reported = $0 }
        let started = await controller.startListening()
        #expect(!started)
        #expect(controller.state == .idle)
        #expect(reported != nil)
    }
}

/// Scriptable fake: delivers queued updates to the controller's callback.
@MainActor
final class MockTranscriber: DictationTranscribing {
    var startError: String?
    private(set) var stopCallCount = 0
    var handler: (@MainActor (DictationUpdate) -> Void)?

    func start(resultHandler: @escaping @MainActor (DictationUpdate) -> Void) async throws {
        if let startError { throw MockError.start(startError) }
        handler = resultHandler
    }

    func stop() {
        stopCallCount += 1
    }

    enum MockError: Error {
        case start(String)
    }
}
