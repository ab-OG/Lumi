import Foundation
import ProviderConversation
import ProviderMessageSender
import Testing

@testable import RoutinesPlugin

/// In-memory capability fake recording the orchestration sequence.
@MainActor
final class MockRoutineRunCapability: RoutineRunCapability {
    private(set) var createdConversations: [String] = []
    private(set) var committedMessages: [(String, UUID)] = []
    private(set) var startedCommits: [MessageSendCommit] = []
    private(set) var createdCommitCounter = 0

    var shouldFailConversationCreation = false
    var emptyPromptReturn = false

    @discardableResult
    func createConversation(title: String) throws -> UUID {
        if shouldFailConversationCreation {
            throw MockError.conversationCreationFailed
        }
        createdConversations.append(title)
        createdCommitCounter += 1
        return UUID()
    }

    func commitUserMessage(_ text: String, conversationID: UUID) throws -> MessageSendCommit? {
        committedMessages.append((text, conversationID))
        if emptyPromptReturn { return nil }
        // MessageSendCommit's shape is owned by ProviderMessageSender; tests
        // only need a stable identity to observe startTurn delivery.
        return MessageSendCommit(conversationID: conversationID, userMessageID: UUID())
    }

    func startTurn(for commit: MessageSendCommit) async {
        startedCommits.append(commit)
    }

    enum MockError: Error { case conversationCreationFailed }
}

@Suite("RoutineRunCoordinator")
struct RoutineRunCoordinatorTests {

    @MainActor
    @Test("A run creates a conversation, commits the prompt, and starts the turn")
    func happyPath() async {
        let capability = MockRoutineRunCapability()
        let coordinator = RoutineRunCoordinator(capability: capability)
        let routine = Routine(
            title: "Morning briefing",
            prompt: "Summarize my inbox",
            schedule: .daily(hour: 8, minute: 30)
        )

        let run = await coordinator.run(routine)

        #expect(run.status == .completed)
        #expect(run.conversationID != nil)
        #expect(capability.createdConversations == ["Morning briefing"])
        #expect(capability.committedMessages.map(\.0) == ["Summarize my inbox"])
        #expect(capability.startedCommits.count == 1)
        #expect(run.errorDescription == nil)
    }

    @MainActor
    @Test("Conversation-creation failure produces a failed run without a conversation")
    func creationFailure() async {
        let capability = MockRoutineRunCapability()
        capability.shouldFailConversationCreation = true
        let coordinator = RoutineRunCoordinator(capability: capability)
        let routine = Routine(title: "t", prompt: "p", schedule: .interval(minutes: 30))

        let run = await coordinator.run(routine)

        #expect(run.status == .failed)
        #expect(run.conversationID == nil)
        #expect(run.errorDescription != nil)
        #expect(capability.committedMessages.isEmpty)
    }

    @MainActor
    @Test("A nil commit (empty prompt) is reported as a failed run")
    func emptyCommitFails() async {
        let capability = MockRoutineRunCapability()
        capability.emptyPromptReturn = true
        let coordinator = RoutineRunCoordinator(capability: capability)
        let routine = Routine(title: "t", prompt: "", schedule: .interval(minutes: 30))

        let run = await coordinator.run(routine)

        #expect(run.status == .failed)
        #expect(run.finishedAt != nil)
        #expect(capability.startedCommits.isEmpty)
    }

    @MainActor
    @Test("A routine prompt is committed verbatim, never wrapped in extra instructions")
    func promptCommittedVerbatim() async {
        let capability = MockRoutineRunCapability()
        let coordinator = RoutineRunCoordinator(capability: capability)
        let prompt = "Do exactly this and nothing else."
        let routine = Routine(title: "t", prompt: prompt, schedule: .interval(minutes: 5))

        _ = await coordinator.run(routine)

        #expect(capability.committedMessages.first?.0 == prompt)
    }
}
