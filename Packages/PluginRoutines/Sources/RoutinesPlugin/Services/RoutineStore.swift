import Foundation

/// JSON-file persistence for routines and their run history.
///
/// Lives inside the plugin-owned data directory provided by
/// `StorageProviding`, consistent with the other plugins. Writes are atomic;
/// run history is capped per routine so long-running installs do not grow
/// the file without bound.
struct RoutineStore {
    /// Maximum retained runs per routine.
    static let runsPerRoutineLimit = 50

    private let routinesURL: URL
    private let runsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    /// Designated initializer with explicit file URLs (injectable for tests).
    init(routinesURL: URL, runsURL: URL) {
        self.routinesURL = routinesURL
        self.runsURL = runsURL
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    /// Builds a store rooted at the plugin data directory.
    static func inDirectory(_ directory: URL) -> RoutineStore {
        RoutineStore(
            routinesURL: directory.appendingPathComponent("routines.json"),
            runsURL: directory.appendingPathComponent("runs.json")
        )
    }

    // MARK: - Routines

    func loadRoutines() throws -> [Routine] {
        try load([Routine].self, from: routinesURL)
    }

    func saveRoutines(_ routines: [Routine]) throws {
        try write(routines, to: routinesURL)
    }

    // MARK: - Runs

    func loadRuns() throws -> [RoutineRun] {
        try load([RoutineRun].self, from: runsURL)
    }

    /// Appends a run, trimming history to `runsPerRoutineLimit` per routine.
    func appendRun(_ run: RoutineRun, runs: [RoutineRun]) throws -> [RoutineRun] {
        var updated = runs + [run]
        let byRoutine = Dictionary(grouping: updated, by: \.routineID)
        var excessIDs = Set<UUID>()
        for (_, runsForRoutine) in byRoutine {
            let overflow = runsForRoutine
                .sorted { $0.startedAt > $1.startedAt }
                .dropFirst(Self.runsPerRoutineLimit)
            for stale in overflow {
                excessIDs.insert(stale.id)
            }
        }
        if !excessIDs.isEmpty {
            updated.removeAll { excessIDs.contains($0.id) }
        }
        try write(updated, to: runsURL)
        return updated
    }

    func saveRuns(_ runs: [RoutineRun]) throws {
        try write(runs, to: runsURL)
    }

    // MARK: - File helpers

    private func load<T: Decodable>(_ type: T.Type, from url: URL) throws -> T {
        guard FileManager.default.fileExists(atPath: url.path) else {
            // First launch: an absent file is an empty collection, not an error.
            if T.self == [Routine].self {
                return (try? decoder.decode(T.self, from: Data("[]".utf8)))!
            }
            if T.self == [RoutineRun].self {
                return (try? decoder.decode(T.self, from: Data("[]".utf8)))!
            }
            throw CocoaError(.fileReadUnknown)
        }
        let data = try Data(contentsOf: url)
        return try decoder.decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T, to url: URL) throws {
        let data = try encoder.encode(value)
        let directory = url.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try data.write(to: url, options: .atomic)
    }
}
