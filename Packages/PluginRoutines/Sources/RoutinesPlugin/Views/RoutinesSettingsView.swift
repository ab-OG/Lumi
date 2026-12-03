import SwiftUI

/// Settings pane for managing routines and inspecting run history.
struct RoutinesSettingsView: View {
    @StateObject private var viewModel: RoutinesViewModel
    @State private var isAddingRoutine = false

    init(viewModel: RoutinesViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: pluginLocalization.string("Routines"))
                        .font(.headline)
                    Text(verbatim: pluginLocalization.string(
                        "Saved prompts that start a conversation automatically. Runs only while the app is open; missed times are skipped."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    isAddingRoutine = true
                } label: {
                    Label(
                        pluginLocalization.string("New Routine"),
                        systemImage: "plus"
                    )
                }
            }

            if viewModel.routines.isEmpty {
                Text(verbatim: pluginLocalization.string("No routines yet"))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            } else {
                List {
                    ForEach(viewModel.routines) { routine in
                        RoutineRowView(viewModel: viewModel, routine: routine)
                    }
                }
                .listStyle(.inset)
            }
        }
        .padding(16)
        .sheet(isPresented: $isAddingRoutine) {
            RoutineEditorView(viewModel: viewModel, existing: nil)
        }
    }
}

/// One routine row: summary, enable toggle, run now, edit, delete.
private struct RoutineRowView: View {
    @ObservedObject var viewModel: RoutinesViewModel
    let routine: Routine
    @State private var isEditing = false
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: routine.title)
                    .font(.body.weight(.medium))
                Spacer()
                Toggle("", isOn: Binding(
                    get: { routine.isEnabled },
                    set: { viewModel.setEnabled($0, for: routine) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
            }
            Text(verbatim: viewModel.scheduleText(for: routine))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Button(pluginLocalization.string("Run now")) {
                    viewModel.runNow(routine)
                }
                .disabled(!routine.isEnabled)
                Button(pluginLocalization.string("Edit")) { isEditing = true }
                Spacer()
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Label(pluginLocalization.string("Delete"), systemImage: "trash")
                }
                .confirmationDialog(
                    pluginLocalization.string("Delete routine?"),
                    isPresented: $confirmDelete,
                    titleVisibility: .visible
                ) {
                    Button(pluginLocalization.string("Delete"), role: .destructive) {
                        viewModel.delete(routine)
                    }
                } message: {
                    Text(verbatim: pluginLocalization.string(
                        "This removes the routine and its run history."
                    ))
                }
            }
            .controlSize(.small)

            let history = viewModel.runs(for: routine).prefix(3)
            if !history.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(history)) { run in
                        HStack(spacing: 6) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 5))
                                .foregroundStyle(run.status == .completed ? .green : .secondary)
                            Text(verbatim: Self.runRowText(run))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    let totalCount = viewModel.runs(for: routine).count
                    Text(verbatim: pluginLocalization.count(
                        "%lld run",
                        "%lld runs",
                        for: totalCount
                    ))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                }
                .padding(.leading, 4)
            }
        }
        .padding(.vertical, 2)
        .sheet(isPresented: $isEditing) {
            RoutineEditorView(viewModel: viewModel, existing: routine)
        }
    }

    private static func runRowText(_ run: RoutineRun) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        let status = pluginLocalization.string(run.status.localizationKey)
        return "\(formatter.string(from: run.startedAt)) — \(status)"
    }
}

/// Create-or-edit sheet for a single routine.
struct RoutineEditorView: View {
    @ObservedObject var viewModel: RoutinesViewModel
    let existing: Routine?
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var prompt: String = ""
    @State private var isDaily = true
    @State private var hour = 9
    @State private var minute = 0
    @State private var intervalMinutes = 60

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: pluginLocalization.string(
                existing == nil ? "New Routine" : "Edit Routine"
            ))
            .font(.headline)

            LabeledContent(pluginLocalization.string("Title")) {
                TextField(
                    pluginLocalization.string("Morning briefing"),
                    text: $title
                )
                .textFieldStyle(.roundedBorder)
            }
            LabeledContent(pluginLocalization.string("Prompt")) {
                TextEditor(text: $prompt)
                    .frame(minHeight: 80)
                    .border(.quaternary)
            }

            Picker(pluginLocalization.string("Schedule"), selection: $isDaily) {
                Text(verbatim: pluginLocalization.string("Daily")).tag(true)
                Text(verbatim: pluginLocalization.string("Interval")).tag(false)
            }
            .pickerStyle(.segmented)

            if isDaily {
                LabeledContent(pluginLocalization.string("Time")) {
                    HStack {
                        Stepper(value: $hour, in: 0...23) {
                            Text(verbatim: String(format: "%02d", hour))
                        }
                        Text(verbatim: ":")
                        Stepper(value: $minute, in: 0...59) {
                            Text(verbatim: String(format: "%02d", minute))
                        }
                    }
                }
            } else {
                Stepper(value: $intervalMinutes, in: 5...10_080, step: 5) {
                    Text(verbatim: RoutineScheduleText.summary(for: .interval(minutes: intervalMinutes)))
                }
            }

            HStack {
                Spacer()
                Button(pluginLocalization.string("Cancel")) { dismiss() }
                Button(pluginLocalization.string("Save")) {
                    save()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 460)
        .onAppear(perform: populateFromExisting)
    }

    private func populateFromExisting() {
        guard let existing else { return }
        title = existing.title
        prompt = existing.prompt
        switch existing.schedule {
        case .daily(let h, let m):
            isDaily = true
            hour = h
            minute = m
        case .interval(let minutes):
            isDaily = false
            intervalMinutes = max(minutes, 5)
        }
    }

    private func save() {
        let schedule: RoutineSchedule = isDaily
            ? .daily(hour: hour, minute: minute)
            : .interval(minutes: intervalMinutes)
        if var existing {
            existing.title = title
            existing.prompt = prompt
            existing.schedule = schedule
            viewModel.update(existing)
        } else {
            viewModel.addRoutine(title: title, prompt: prompt, schedule: schedule)
        }
    }
}
