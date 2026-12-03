import Foundation
import Testing

@testable import RoutinesPlugin

/// Next-fire computation for both schedule kinds.
@Suite("RoutineScheduleFire")
struct RoutineScheduleFireTests {

    private func calendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return calendar
    }

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    @Test("Daily schedule fires later the same day when the slot is ahead")
    func dailySameDay() {
        let cal = calendar()
        let now = date(2026, 12, 3, 8, 0, cal)
        let fire = RoutineScheduleFire.nextDailyFire(hour: 9, minute: 30, after: now, calendar: cal)
        #expect(fire > now)
        let components = cal.dateComponents([.day, .hour, .minute], from: fire)
        #expect(components.day == 3)
        #expect(components.hour == 9)
        #expect(components.minute == 30)
    }

    @Test("Daily schedule rolls to tomorrow when today's slot has passed")
    func dailyNextDay() {
        let cal = calendar()
        let now = date(2026, 12, 3, 10, 0, cal)
        let fire = RoutineScheduleFire.nextDailyFire(hour: 9, minute: 30, after: now, calendar: cal)
        let components = cal.dateComponents([.day, .hour, .minute], from: fire)
        #expect(components.day == 4)
        #expect(components.hour == 9)
        #expect(components.minute == 30)
    }

    @Test("Daily schedule skips missed days instead of replaying them")
    func dailySkipsMissedSlots() {
        let cal = calendar()
        // App was closed for three days; next fire is tomorrow's slot, not yesterday's.
        let now = date(2026, 12, 7, 10, 0, cal)
        let fire = RoutineScheduleFire.nextDailyFire(hour: 9, minute: 0, after: now, calendar: cal)
        #expect(cal.dateComponents([.day], from: fire).day == 8)
    }

    @Test("Interval schedule anchors on the last run")
    func intervalAnchorsOnLastRun() {
        let now = Date(timeIntervalSince1970: 1_800_000)
        let lastRun = now.addingTimeInterval(-600)
        let fire = RoutineScheduleFire.nextFire(
            for: .interval(minutes: 30),
            lastRunAt: lastRun,
            now: now
        )
        #expect(fire == lastRun.addingTimeInterval(1_800))
    }

    @Test("Interval schedule without a prior run waits one full interval")
    func intervalFirstRunDelays() {
        let now = Date(timeIntervalSince1970: 1_800_000)
        let fire = RoutineScheduleFire.nextFire(
            for: .interval(minutes: 15),
            lastRunAt: nil,
            now: now
        )
        #expect(fire == now.addingTimeInterval(900))
    }
}

/// Due-selection across a mixed set of routines.
@Suite("RoutineScheduler due selection")
struct RoutineSchedulerDueTests {

    @MainActor
    @Test("Disabled routines are never due")
    func disabledNotDue() {
        let routine = Routine(
            title: "t",
            prompt: "p",
            schedule: .interval(minutes: 1),
            isEnabled: false,
            lastRunAt: Date.distantPast
        )
        #expect(RoutineScheduler.dueRoutines(in: [routine], now: Date()).isEmpty)
    }

    @MainActor
    @Test("An overdue interval routine is due exactly once per evaluation")
    func overdueIntervalIsDue() {
        let routine = Routine(
            title: "t",
            prompt: "p",
            schedule: .interval(minutes: 5),
            isEnabled: true,
            lastRunAt: Date().addingTimeInterval(-600)
        )
        #expect(RoutineScheduler.dueRoutines(in: [routine], now: Date()).count == 1)
    }

    @MainActor
    @Test("A future daily slot is not due")
    func futureDailyNotDue() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 8))!
        let routine = Routine(
            title: "t",
            prompt: "p",
            schedule: .daily(hour: 23, minute: 0),
            isEnabled: true
        )
        #expect(RoutineScheduler.dueRoutines(in: [routine], now: now, calendar: cal).isEmpty)
    }
}
