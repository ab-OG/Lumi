import Foundation

/// When a routine fires.
///
/// V1 keeps the model intentionally small: a fixed daily time on the local
/// calendar, or a fixed interval measured from the last completed run.
/// Natural-language cadences can be layered on top later without changing
/// the stored shape (the enum is Codable with an explicit discriminator).
enum RoutineSchedule: Equatable, Codable, Hashable {
    /// Fire every day at `hour:minute` local time.
    case daily(hour: Int, minute: Int)
    /// Fire every `minutes` after the previous run started.
    case interval(minutes: Int)

    /// Human-readable schedule summary using localized fragments.
    /// The caller fills `%@`/`%lld` via `RoutineScheduleText`.
    var summaryArguments: ScheduleSummary {
        switch self {
        case .daily(let hour, let minute):
            return .daily(hour: hour, minute: minute)
        case .interval(let minutes):
            return .interval(minutes: minutes)
        }
    }

    enum ScheduleSummary: Equatable {
        case daily(hour: Int, minute: Int)
        case interval(minutes: Int)
    }
}

/// A saved prompt that runs on a schedule.
struct Routine: Identifiable, Equatable, Codable {
    var id: UUID
    var title: String
    var prompt: String
    var schedule: RoutineSchedule
    var isEnabled: Bool
    var createdAt: Date
    /// When the routine last started a run (drives interval scheduling).
    var lastRunAt: Date?
    /// Conversation created by the most recent run, for navigation.
    var lastConversationID: UUID?

    init(
        id: UUID = UUID(),
        title: String,
        prompt: String,
        schedule: RoutineSchedule,
        isEnabled: Bool = true,
        createdAt: Date = Date(),
        lastRunAt: Date? = nil,
        lastConversationID: UUID? = nil
    ) {
        self.id = id
        self.title = title
        self.prompt = prompt
        self.schedule = schedule
        self.isEnabled = isEnabled
        self.createdAt = createdAt
        self.lastRunAt = lastRunAt
        self.lastConversationID = lastConversationID
    }
}
