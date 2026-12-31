import SwiftUI

struct CalendarEntryDialog: View {
    let workspace: WorkspaceModel
    let onAdded: (RecordedSession) -> Void
    @State private var draft: CalendarEntryDraft
    @State private var error: String?
    @State private var invalidDuration = false
    @State private var choosingDate = false

    @State private var taskSearchName = ""
    @State private var expanded: Field?
    @FocusState private var focused: Field?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.self) private var environment
    private enum Field: Hashable { case project, task, date }

    init(workspace: WorkspaceModel, initialDate: Date, initialProjectID: String? = nil, onAdded: @escaping (RecordedSession) -> Void = { _ in }) {
        self.workspace = workspace
        self.onAdded = onAdded
        _draft = State(initialValue: CalendarEntryDraft(projectID: initialProjectID ?? workspace.selectedProject?.id ?? FocusProject.unassigned.id, date: initialDate))
    }
    private var validName: Bool { draft.task.trimmingCharacters(in: .whitespacesAndNewlines).count <= 200 }
    private var project: FocusProject { workspace.projects.first { $0.id == draft.projectID } ?? .unassigned }
    private var suggestions: [CalendarEntryTaskSuggestion] { workspace.entryTaskSuggestions(on: draft.date, projectID: draft.projectID) }
    private var accent: Color { project.labelColor(in: environment) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add entry").font(.system(size: 24, weight: .semibold))
            VStack(spacing: 5) {
                if expanded == .project {
                    InlineProjectPicker(workspace: workspace, selectedID: draft.projectID, onSelect: { selected in
                        draft.projectID = selected?.id ?? FocusProject.unassigned.id
                    }, onCancel: { expanded = nil; focused = .project })
                    .frame(height: 170)
                } else {
                    Button { expanded = .project } label: {
                        Label(project.name, systemImage: "folder").lineLimit(1)
                            .font(.system(size: 16, weight: .semibold)).foregroundStyle(accent).padding(6)
                    }
                    .buttonStyle(SuggestionRowStyle()).focused($focused, equals: .project)
                    .accessibilityLabel("Entry project").accessibilityValue(project.name).help("Choose a project")
                }
                if expanded == .task {
                    CalendarEntryTaskPicker(name: $taskSearchName, suggestions: suggestions, onSelect: { suggestion in
                        draft.task = suggestion.title
                        draft.reference = suggestion.reference
                        closeTask()
                    }, onUseName: {
                        draft.task = taskSearchName
                        draft.reference = nil
                        closeTask()
                    }, onClose: closeTask)
                    .frame(height: 170)
                } else {
                    Button { taskSearchName = draft.task; expanded = .task } label: {
                        Text(draft.task.isEmpty ? "Choose a task" : draft.task)
                            .font(.system(size: 20, weight: .semibold)).multilineTextAlignment(.center)
                            .lineLimit(2).padding(4)
                    }
                    .buttonStyle(SuggestionRowStyle()).focused($focused, equals: .task)
                    .accessibilityLabel("Entry task name").accessibilityValue(draft.task.isEmpty ? "Unnamed task" : draft.task)
                    .help("Search tasks or enter a new name")
                }
                if !validName { Text("Use 200 characters or fewer.").font(.caption).foregroundStyle(KeepTheme.danger) }
                if draft.reference != nil {
                    HStack {
                        Text("Linked to the selected task or habit").font(.caption)
                        Button("Unlink") { draft.reference = nil }.buttonStyle(.plain).foregroundStyle(accent)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            Divider()
            dateSelection
            EntryTimeFields(context: draft.timeContext(project: project, calendar: workspace.calendar), accent: accent,
                            start: $draft.startTime, end: $draft.endTime, invalidDuration: $invalidDuration, submit: add)
            if let error { Text(error).font(.caption).foregroundStyle(KeepTheme.danger).fixedSize(horizontal: false, vertical: true) }
            Divider()
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(WorkspaceGlassButton()).keyboardShortcut(.cancelAction)
                Spacer()
                Button(action: add) { Label("Add entry", systemImage: "plus") }
                    .buttonStyle(WorkspaceGlassButton(primary: true, primaryColor: accent)).keyboardShortcut(.defaultAction)
                    .disabled(!workspace.canTrack || !validName || invalidDuration || expanded != nil)
            }
        }
        .padding(26).frame(width: 500)
        .tint(accent).workspacePresentation()
        .keepMotion(KeepMotion.selection, value: draft.projectID)
        .keepMotion(KeepMotion.expand, value: expanded)
        .environment(\.calendar, workspace.calendar).environment(\.timeZone, workspace.calendar.timeZone)
        .onChange(of: draft.date) { draft.reference = nil; error = nil }
        .onChange(of: draft.projectID) { error = nil }
        .onChange(of: draft.startTime) { error = nil }
        .onChange(of: draft.endTime) { error = nil }
    }

    private func closeTask() {
        expanded = nil
        focused = .task
    }

    private var dateSelection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Date").font(.system(size: 12, weight: .medium))
            Button { choosingDate = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "calendar").foregroundStyle(accent)
                    Text(draft.date, format: Date.FormatStyle(date: .complete, time: .omitted, calendar: workspace.calendar, timeZone: workspace.calendar.timeZone))
                        .font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.ink)
                    Spacer()
                    Image(systemName: "chevron.down").keepChevron(choosingDate).font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
                }.padding(.horizontal, 12).frame(minHeight: 36).background { GlassControlSurface() }
                    .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(focused == .date ? accent : .clear, lineWidth: focused == .date ? 2 : 1).allowsHitTesting(false) }
            }.buttonStyle(.plain).focused($focused, equals: .date).accessibilityLabel("Entry date")
                .accessibilityValue(TaskDay.id(for: draft.date, calendar: workspace.calendar))
                .popover(isPresented: $choosingDate) {
                    TaskDatePicker(date: draft.date, calendar: workspace.calendar, confirmationTitle: "Use date", latestDate: .now) { date in
                        draft.date = date; choosingDate = false; focused = .date
                    }.onExitCommand { choosingDate = false }
                }
        }
    }
    private func add() {
        guard expanded == nil, !invalidDuration, workspace.canTrack, validName else { return }
        do { let entry = try workspace.addCalendarEntry(draft); onAdded(entry); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
