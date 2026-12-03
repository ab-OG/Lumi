import Foundation
import Testing

@testable import RoutinesPlugin

/// JSON store round-trips and history capping.
@Suite("RoutineStore")
struct RoutineStoreTests {

    private func makeStore() throws -> (RoutineStore, URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("routines-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return (RoutineStore.inDirectory(directory), directory)
    }

    @Test("Empty store loads as no routines")
    func emptyLoad() throws {
        let (store, _) = try makeStore()
        #expect(try store.loadRoutines().isEmpty)
        #expect(try store.loadRuns().isEmpty)
    }

    @Test("Routines round-trip through JSON with schedule details")
    func routineRoundTrip() throws {
        let (store, _) = try makeStore()
        let routine = Routine(
            title: "Morning briefing",
            prompt: "Summarize my inbox",
            schedule: .daily(hour: 8, minute: 30),
            createdAt: Date(timeIntervalSince1970: 1_800_000)
        )
        try store.saveRoutines([routine])
        let loaded = try store.loadRoutines()
        #expect(loaded == [routine])
    }

    @Test("Append caps run history at the per-routine limit")
    func runHistoryCapping() throws {
        let (store, _) = try makeStore()
        let routineID = UUID()
        var runs: [RoutineRun] = []
        for index in 0..<(RoutineStore.runsPerRoutineLimit + 10) {
            let run = RoutineRun(
                routineID: routineID,
                startedAt: Date(timeIntervalSince1970: TimeInterval(1_800_000 + index * 60)),
                status: .completed
            )
            runs = try store.appendRun(run, runs: runs)
        }
        let loaded = try store.loadRuns()
        #expect(loaded.count == RoutineStore.runsPerRoutineLimit)
        // The oldest runs were trimmed, not the newest.
        #expect(loaded.map(\.startedAt).min()! > Date(timeIntervalSince1970: 1_800_000))
    }

    @Test("Capping is per routine and does not drop another routine's history")
    func cappingIsPerRoutine() throws {
        let (store, _) = try makeStore()
        let a = UUID(), b = UUID()
        var runs: [RoutineRun] = []
        for index in 0..<(RoutineStore.runsPerRoutineLimit + 2) {
            let run = RoutineRun(
                routineID: a,
                startedAt: Date(timeIntervalSince1970: TimeInterval(1_800_000 + index * 60)),
                status: .completed
            )
            runs = try store.appendRun(run, runs: runs)
        }
        let single = RoutineRun(routineID: b, startedAt: Date(), status: .completed)
        runs = try store.appendRun(single, runs: runs)
        #expect(runs.filter { $0.routineID == b }.count == 1)
        #expect(runs.filter { $0.routineID == a }.count == RoutineStore.runsPerRoutineLimit)
    }
}
