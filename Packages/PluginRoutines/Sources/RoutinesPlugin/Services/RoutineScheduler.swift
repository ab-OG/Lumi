import Foundation
import os

/// Fires enabled routines on their schedules while the app is running.
///
/// Scheduling policy (documented behavior, mirrored in the settings UI):
/// - A missed slot is skipped, never replayed. If the app was closed at the
///   scheduled time, the routine fires at its next scheduled slot.
/// - Daily routines fire at their local-time slot; interval routines fire
///   relative to their last run.
/// - The evaluator runs on a coarse 30-second poll instead of one timer per
///   routine, so adding/removing routines never races timer lifecycle.
@MainActor
final class RoutineScheduler {
    static let pollInterval: TimeInterval = 30

    private let pollTimer: DispatchSourceTimer
    private let evaluate: () -> Void
    private var isSuspended = true

    /// - Parameter evaluate: called on the main actor every poll tick.
    init(evaluate: @escaping () -> Void) {
        self.evaluate = evaluate
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + Self.pollInterval, repeating: Self.pollInterval)
        timer.setEventHandler { [evaluate] in
            evaluate()
        }
        self.pollTimer = timer
    }

    deinit {
        pollTimer.cancel()
    }

    func start() {
        guard isSuspended else { return }
        isSuspended = false
        pollTimer.resume()
    }

    func stop() {
        guard !isSuspended else { return }
        isSuspended = true
        pollTimer.suspend()
    }

    /// Which routines are due at `now`, given the store contents.
    ///
    /// A routine is due when it is enabled and its next fire date is not in
    /// the future. Intervals anchored in the past (app slept through them)
    /// fire once now, then re-anchor to this run.
    static func dueRoutines(
        in routines: [Routine],
        now: Date,
        calendar: Calendar = .current
    ) -> [Routine] {
        routines.filter { routine in
            guard routine.isEnabled else { return false }
            let fire = RoutineScheduleFire.nextFire(
                for: routine.schedule,
                lastRunAt: routine.lastRunAt,
                now: now,
                calendar: calendar
            )
            return fire <= now
        }
    }
}
