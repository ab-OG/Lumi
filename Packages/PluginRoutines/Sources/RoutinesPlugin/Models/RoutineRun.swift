import Foundation

/// One execution of a routine.
struct RoutineRun: Identifiable, Equatable, Codable {
    enum Status: String, Codable {
        case running
        case completed
        case failed
        case cancelled

        /// Localization key for the status label.
        var localizationKey: String {
            switch self {
            case .running: return "Running"
            case .completed: return "Completed"
            case .failed: return "Failed"
            case .cancelled: return "Cancelled"
            }
        }
    }

    var id: UUID
    var routineID: UUID
    var startedAt: Date
    var finishedAt: Date?
    var status: Status
    /// Conversation created for this run, for navigation.
    var conversationID: UUID?
    /// Failure description when `status == .failed`.
    var errorDescription: String?

    init(
        id: UUID = UUID(),
        routineID: UUID,
        startedAt: Date = Date(),
        finishedAt: Date? = nil,
        status: Status = .running,
        conversationID: UUID? = nil,
        errorDescription: String? = nil
    ) {
        self.id = id
        self.routineID = routineID
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.status = status
        self.conversationID = conversationID
        self.errorDescription = errorDescription
    }
}
