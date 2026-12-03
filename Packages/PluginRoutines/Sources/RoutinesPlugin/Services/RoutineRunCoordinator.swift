import Foundation
import ProviderConversation
import ProviderMessageSender

/// Executes one routine run: create (or reuse) a conversation, commit the
/// routine's prompt as a user message, and start the turn through the normal
/// message-sending pipeline so agent-loop, tools, and approvals all apply.
///
/// Mirrors `GoalForkCoordinator`: the orchestration depends on a narrow
/// capability boundary instead of the wide provider interfaces, which keeps
/// the flow testable without a live kernel.
@MainActor
protocol RoutineRunCapability: AnyObject {
    /// Creates a conversation and returns its ID.
    @discardableResult
    func createConversation(title: String) throws -> UUID

    /// Commits a user message to the conversation; returns nil for empty text.
    func commitUserMessage(_ text: String, conversationID: UUID) throws -> MessageSendCommit?

    /// Starts the turn for the given commit.
    func startTurn(for commit: MessageSendCommit) async
}

/// Adapts the kernel's conversation + message-sending providers to
/// `RoutineRunCapability`.
@MainActor
final class RoutineRunCapabilityAdapter: RoutineRunCapability {
    private let conversations: any ConversationManaging
    private let messageSender: any MessageSendingProviding

    init(
        conversations: any ConversationManaging,
        messageSender: any MessageSendingProviding
    ) {
        self.conversations = conversations
        self.messageSender = messageSender
    }

    @discardableResult
    func createConversation(title: String) throws -> UUID {
        try conversations.createConversation(
            title: title,
            projectPath: nil,
            providerID: nil,
            modelName: nil
        )
    }

    func commitUserMessage(_ text: String, conversationID: UUID) throws -> MessageSendCommit? {
        // Must use the explicit-attachment overload with empty arrays: the
        // convenience overload consumes the sender's globally pending
        // image/file attachments that belong to the user's next message.
        try messageSender.commitUserMessage(
            text,
            imageAttachments: [],
            fileAttachments: [],
            conversationID: conversationID
        )
    }

    func startTurn(for commit: MessageSendCommit) async {
        await messageSender.startTurn(for: commit)
    }
}

/// Orchestrates a single routine run and reports the outcome.
@MainActor
final class RoutineRunCoordinator {
    private let capability: any RoutineRunCapability

    init(capability: any RoutineRunCapability) {
        self.capability = capability
    }

    /// Runs `routine` in a fresh conversation titled after the routine.
    ///
    /// Returns the finished run record. Failures after conversation creation
    /// are reported as a `.failed` run (the conversation is kept so the user
    /// can inspect what happened); failures before it produce `.failed` with
    /// no conversation.
    func run(_ routine: Routine) async -> RoutineRun {
        var run = RoutineRun(routineID: routine.id)

        do {
            let conversationID = try capability.createConversation(title: routine.title)
            run.conversationID = conversationID

            guard let commit = try capability.commitUserMessage(
                routine.prompt,
                conversationID: conversationID
            ) else {
                run.status = .failed
                run.finishedAt = Date()
                run.errorDescription = "Empty prompt"
                return run
            }
            await capability.startTurn(for: commit)
            run.status = .completed
            run.finishedAt = Date()
            return run
        } catch {
            run.status = .failed
            run.finishedAt = Date()
            run.errorDescription = error.localizedDescription
            return run
        }
    }
}
