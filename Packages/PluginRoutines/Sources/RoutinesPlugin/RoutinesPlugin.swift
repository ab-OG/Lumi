import Foundation
import KernelCore
import LumiLoggingKit
import os
import ProviderConversation
import ProviderMessageSender
import ProviderSettingView
import ProviderStorage
import SwiftUI

/// Scheduled prompts: saved routines that start an agent turn on a schedule.
///
/// Runs go through the normal message-sending pipeline, so agent-loop,
/// tools, and approval states apply unchanged. Routines fire only while the
/// app is running; a missed slot is skipped, not replayed.
@MainActor
public final class RoutinesPlugin: SuperPlugin, SuperLog {
    nonisolated static let logger = Logger(subsystem: "com.coffic.lumi.plugin.routines", category: "Routines")
    public let id = "com.coffic.lumi.plugin.routines"
    public let order = 92
    public let metadata = PluginMetadata(
        id: "com.coffic.lumi.plugin.routines",
        name: "Routines",
        description: "Run saved prompts automatically on a schedule.",
        category: .chat,
        stage: .preview,
        policy: .alwaysOn
    )

    private var store: RoutineStore?
    private var coordinator: RoutineRunCoordinator?
    private var scheduler: RoutineScheduler?
    private var viewModel = RoutinesViewModel()

    public init() {}

    public func onBoot(kernel: KernelCoreContainer) throws {
        guard let storage = kernel.resolveProvider((any StorageProviding).self) else {
            Self.logger.error("\(Self.t) Storage service not available")
            return
        }
        store = RoutineStore.inDirectory(storage.pluginDataDirectory(for: id))

        guard let conversations = kernel.resolveProvider((any ConversationManaging).self),
              let messageSender = kernel.resolveProvider((any MessageSendingProviding).self) else {
            Self.logger.error("\(Self.t) Conversation/message providers not found; run actions disabled")
            return
        }
        coordinator = RoutineRunCoordinator(
            capability: RoutineRunCapabilityAdapter(
                conversations: conversations,
                messageSender: messageSender
            )
        )

        viewModel.attach(store: store, coordinator: coordinator)
        viewModel.reload()

        let scheduler = RoutineScheduler { [weak self] in
            self?.evaluateDueRoutines()
        }
        self.scheduler = scheduler
        scheduler.start()

        kernel.resolveProvider((any SettingViewProviding).self)?.addEntries([
            SettingEntryItem(
                id: "\(id).settings",
                title: metadata.name,
                systemImage: "clock.badge.checkmark",
                order: order
            ) { [viewModel] in
                RoutinesSettingsView(viewModel: viewModel)
            }
        ])
    }

    public func onShutdown(kernel: KernelCoreContainer) throws {
        scheduler?.stop()
        scheduler = nil
        coordinator = nil
        store = nil
    }

    public func onDisable(kernel: KernelCoreContainer) async throws {
        scheduler?.stop()
    }

    public func onEnable(kernel: KernelCoreContainer) async throws {
        viewModel.reload()
        scheduler?.start()
    }

    /// Poll tick: run every routine that is due, then re-anchor schedules.
    private func evaluateDueRoutines() {
        guard let store, let coordinator else { return }
        let routines = (try? store.loadRoutines()) ?? []
        let due = RoutineScheduler.dueRoutines(in: routines, now: Date())
        guard !due.isEmpty else { return }
        for routine in due {
            Task { [weak self] in
                await self?.performRun(routine: routine, store: store, coordinator: coordinator)
            }
        }
    }

    /// Runs one routine: record the run, re-anchor the schedule, persist.
    private func performRun(
        routine: Routine,
        store: RoutineStore,
        coordinator: RoutineRunCoordinator
    ) async {
        let runs = (try? store.loadRuns()) ?? []
        let run = await coordinator.run(routine)

        // Re-read routines: the user may have edited them while the run was
        // in flight. Only the fields this run owns are updated.
        var routines = (try? store.loadRoutines()) ?? []
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[index].lastRunAt = run.startedAt
            routines[index].lastConversationID = run.conversationID
            try? store.saveRoutines(routines)
        }
        _ = try? store.appendRun(run, runs: runs)
        viewModel.reload()
    }
}
