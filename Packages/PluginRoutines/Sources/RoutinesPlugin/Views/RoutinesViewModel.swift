import Foundation
import SwiftUI

/// View model backing the Routines settings pane.
///
/// Owns the in-memory copy of routines and runs; all mutations go through
/// the store so the JSON files stay authoritative. Run-now and scheduled
/// runs share `RoutineRunCoordinator`.
@MainActor
final class RoutinesViewModel: ObservableObject {
    @Published private(set) var routines: [Routine] = []
    @Published private(set) var runs: [RoutineRun] = []
    @Published var lastActionMessage: String?

    private var store: RoutineStore?
    private var coordinator: RoutineRunCoordinator?

    func attach(store: RoutineStore?, coordinator: RoutineRunCoordinator?) {
        self.store = store
        self.coordinator = coordinator
    }

    func reload() {
        guard let store else { return }
        let loadedRoutines = (try? store.loadRoutines()) ?? []
        let loadedRuns = (try? store.loadRuns()) ?? []
        routines = loadedRoutines.sorted { $0.createdAt < $1.createdAt }
        runs = loadedRuns.sorted { $0.startedAt > $1.startedAt }
    }

    func addRoutine(title: String, prompt: String, schedule: RoutineSchedule) {
        guard let store else { return }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, !trimmedPrompt.isEmpty else { return }
        var routine = Routine(title: trimmedTitle, prompt: trimmedPrompt, schedule: schedule)
        // A never-run interval routine fires one full interval after creation.
        routine.lastRunAt = nil
        var routines = (try? store.loadRoutines()) ?? []
        routines.append(routine)
        try? store.saveRoutines(routines)
        reload()
    }

    func update(_ routine: Routine) {
        guard let store else { return }
        var routines = (try? store.loadRoutines()) ?? []
        guard let index = routines.firstIndex(where: { $0.id == routine.id }) else { return }
        routines[index] = routine
        try? store.saveRoutines(routines)
        reload()
    }

    func delete(_ routine: Routine) {
        guard let store else { return }
        var routines = (try? store.loadRoutines()) ?? []
        routines.removeAll { $0.id == routine.id }
        try? store.saveRoutines(routines)
        var runs = (try? store.loadRuns()) ?? []
        runs.removeAll { $0.routineID == routine.id }
        try? store.saveRuns(runs)
        reload()
    }

    func setEnabled(_ enabled: Bool, for routine: Routine) {
        var updated = routine
        updated.isEnabled = enabled
        update(updated)
    }

    /// Runs a routine immediately (same pipeline as scheduled runs).
    func runNow(_ routine: Routine) {
        guard let store, let coordinator else { return }
        Task { [weak self] in
            let runs = (try? store.loadRuns()) ?? []
            let run = await coordinator.run(routine)
            var routines = (try? store.loadRoutines()) ?? []
            if let index = routines.firstIndex(where: { $0.id == routine.id }) {
                routines[index].lastRunAt = run.startedAt
                routines[index].lastConversationID = run.conversationID
                try? store.saveRoutines(routines)
            }
            _ = try? store.appendRun(run, runs: runs)
            if run.status == .failed, let error = run.errorDescription {
                self?.lastActionMessage = error
            }
            self?.reload()
        }
    }

    // MARK: - Derived display data

    func runs(for routine: Routine) -> [RoutineRun] {
        runs.filter { $0.routineID == routine.id }
    }

    /// Localized schedule description for a routine.
    func scheduleText(for routine: Routine) -> String {
        RoutineScheduleText.summary(for: routine.schedule)
    }
}

/// Localized schedule summaries.
enum RoutineScheduleText {
    static func summary(for schedule: RoutineSchedule) -> String {
        switch schedule.summaryArguments {
        case .daily(let hour, let minute):
            let time = String(format: "%02d:%02d", hour, minute)
            return String(format: pluginLocalization.string("Daily at %@"), time)
        case .interval(let minutes):
            return String(
                format: pluginLocalization.count(
                    "Every %lld minute",
                    "Every %lld minutes",
                    for: minutes
                ),
                minutes
            )
        }
    }
}
