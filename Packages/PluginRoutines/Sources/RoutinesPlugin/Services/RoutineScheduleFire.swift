import Foundation

/// Pure next-fire computation for `RoutineSchedule`.
///
/// Deliberately free of timers and singletons so it can be unit-tested with
/// fixed dates. Lumi runs on a personal Mac: routines fire only while the
/// app is running. A missed slot (app closed at the scheduled time) is
/// skipped, never replayed — the next fire is the next future slot.
enum RoutineScheduleFire {

    /// Next fire date strictly after `now`.
    ///
    /// - `daily`: the next occurrence of `hour:minute` local time after `now`.
    /// - `interval(minutes:)`: `anchor + minutes`, where the anchor is
    ///   `lastRunAt` when present; without an anchor (never ran) the routine
    ///   fires `intervalDelay` after being enabled, i.e. right after `now`
    ///   once the delay elapses. To keep a never-run routine from firing
    ///   immediately on launch, the first fire is `now + interval`.
    static func nextFire(
        for schedule: RoutineSchedule,
        lastRunAt: Date?,
        now: Date,
        calendar: Calendar = .current
    ) -> Date {
        switch schedule {
        case .daily(let hour, let minute):
            return nextDailyFire(hour: hour, minute: minute, after: now, calendar: calendar)
        case .interval(let minutes):
            let delay = TimeInterval(max(minutes, 1)) * 60
            if let lastRunAt {
                return lastRunAt.addingTimeInterval(delay)
            }
            return now.addingTimeInterval(delay)
        }
    }

    static func nextDailyFire(
        hour: Int,
        minute: Int,
        after now: Date,
        calendar: Calendar
    ) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = hour
        components.minute = minute
        let today = calendar.date(from: components) ?? now
        if today > now {
            return today
        }
        return calendar.date(byAdding: .day, value: 1, to: today) ?? now.addingTimeInterval(86_400)
    }
}
