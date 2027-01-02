import SwiftUI

struct ActiveTargetHeader: View {
    @Bindable var editor: FocusTaskEditor
    let workspace: WorkspaceModel
    var isCompact = false
    @Environment(\.self) private var environment
    enum Presentation { case focus, menuBar }
    var presentation: Presentation = .focus
    var dismissRequest = 0
    var onExpansion: (Bool) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded: Field?
    @State private var showsProjectCreation = false
    @State private var projectButtonHovered = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case project, task
    }

    private var selectedProject: FocusProject? { workspace.selectedProject }
    private var projectColor: Color { selectedProject?.labelColor(in: environment) ?? KeepTheme.Focus.secondary }

    var body: some View {
        targetField
            .environment(\.fillsSelectorSpace, presentation == .menuBar)
            .onChange(of: expanded, initial: true) { _, field in onExpansion(field != nil) }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: expanded)
            .foregroundStyle(KeepTheme.Focus.ink)
            .onChange(of: dismissRequest) {
                if editor.isEditing && (!editor.canCommit || editor.errorMessage != nil) { return }
                cancel()
            }
            .onChange(of: editor.isEditing) { _, editing in
                if !editing && expanded == .task { expanded = nil }
            }
            .onDisappear {
                if presentation == .focus && !editor.commit(to: workspace) { return }
                cancel()
            }
            .sheet(isPresented: $showsProjectCreation, onDismiss: { focusedField = nil }) {
                ProjectEditorDialog(usedColors: Set(workspace.projects.map(\.accent))) { name, accent, rate in
                    let project = try workspace.createProject(name: name, accent: accent, hourlyRate: rate)
                    workspace.selectProject(project)
                }
            }
    }

    private func cancel() {
        if expanded == .task { editor.cancel() }
        expanded = nil
    }

    private func openProject() {
        cancel()
        expanded = .project
    }

    private func openTask() {
        expanded = .task
        editor.begin(in: workspace)
    }

    private var targetField: some View {
        VStack(spacing: expanded == nil ? 14 : 6) {
            if expanded == .project {
                InlineProjectPicker(workspace: workspace, selectedID: selectedProject?.id, onSelect: { workspace.selectProject($0) }, onCancel: cancel, onCreate: {
                    cancel()
                    showsProjectCreation = true
                })
                .transition(expansion)
            } else {
                projectButton
            }
            if expanded == .task {
                TaskSuggestionPicker(editor: editor, workspace: workspace, onSubmit: {
                    if editor.commit(to: workspace) { expanded = nil }
                }, onSelect: { activity in
                    cancel()
                    workspace.selectTask(activity)
                }, onCancel: cancel)
                .transition(expansion)
            } else {
                taskButton
            }
        }
        .frame(maxWidth: presentation == .focus && expanded == nil ? 620 : 420)
    }

    private var expansion: AnyTransition {
        .opacity.combined(with: .scale(scale: 0.94, anchor: .top))
    }

    private var projectButton: some View {
        Button(action: openProject) {
            HStack(spacing: 9) {
                Image(systemName: "folder").foregroundStyle(presentation == .focus ? ButterInk.ink : projectColor)
                Text(selectedProject?.name ?? "No project").lineLimit(1)
                    .contentTransition(.opacity)
                if presentation == .focus { Image(systemName: "chevron.right") }
            }
            .font(.system(size: presentation == .focus ? 18 : 16, weight: presentation == .focus ? .heavy : .medium))
            .padding(6)
            .padding(.horizontal, presentation == .focus ? 10 : 0)
            .background {
                if presentation == .focus { Color.clear.inkPanel(ButterInk.lavender, radius: 12) }
            }
            .background(projectButtonHovered ? KeepTheme.Focus.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
            .keepMotion(KeepMotion.selection, value: selectedProject)
            .keepMotion(KeepMotion.hover, value: projectButtonHovered)
        }
        .buttonStyle(.plain)
        .onHover { projectButtonHovered = $0 }
        .focused($focusedField, equals: .project)
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(focusedField == .project ? KeepTheme.Focus.pine : .clear, lineWidth: 2)
                .allowsHitTesting(false)
        }
        .accessibilityLabel("Select project. Current project: \(selectedProject?.name ?? "No project")")
        .help("Select a project")
    }

    private var taskButton: some View {
        Button(action: openTask) {
            Text(workspace.activeTaskName.isEmpty ? "Choose a task" : workspace.activeTaskName)
                .font(.system(size: expanded != nil ? 16 : isCompact ? 23 : presentation == .focus ? 36 : 28, weight: presentation == .focus ? .black : .medium))
                .multilineTextAlignment(.center).lineLimit(expanded == nil ? 2 : 1).minimumScaleFactor(0.75)
                .padding(4)
        }
        .buttonStyle(.plain)
        .focused($focusedField, equals: .task)
        .overlay {
            RoundedRectangle(cornerRadius: 4).strokeBorder(focusedField == .task ? KeepTheme.Focus.pine : .clear, lineWidth: 2).allowsHitTesting(false)
        }
        .accessibilityLabel("Select or name a task")
        .accessibilityValue(workspace.activeTaskName.isEmpty ? "No task name" : workspace.activeTaskName)
        .help("Choose a recent task or name a new one")
    }
}

struct InlineProjectPicker: View {
    let workspace: WorkspaceModel
    let selectedID: String?
    let onSelect: (FocusProject?) -> Void
    let onCancel: () -> Void
    var onCreate: (() -> Void)? = nil
    @State private var search = ""
    @Environment(\.self) private var environment

    private func choose(_ project: FocusProject?) {
        onSelect(project)
        onCancel()
    }

    var body: some View {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let projects = workspace.projects.filter { query.isEmpty || $0.name.localizedStandardContains(query) }
        let options: [FocusProject?] = query.isEmpty ? [nil] + projects : projects.map { Optional($0) }
        InlineSelector(prompt: "Search projects…", text: $search, count: options.count,
                       height: min(300, 150 + CGFloat(workspace.projects.count) * 34),
                       submit: { index in
                           if let index { choose(options[index]) }
                           else if let first = projects.first { choose(first) }
                       }, cancel: onCancel) { highlight in
            ForEach(options.indices, id: \.self) { index in
                let project = options[index]
                let selected = project?.id == selectedID
                Button { choose(project) } label: {
                    HStack {
                        Image(systemName: "folder")
                            .foregroundStyle(project?.labelColor(in: environment) ?? KeepTheme.Focus.secondary)
                        Text(project?.name ?? "No project").lineLimit(1)
                        Spacer()
                        if selected { Image(systemName: "checkmark").foregroundStyle(KeepTheme.Focus.pine) }
                    }
                    .padding(.horizontal, 10).frame(height: 32).contentShape(Rectangle())
                }
                .buttonStyle(SuggestionRowStyle())
                .background(index == highlight ? KeepTheme.Focus.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .id(index)
            }
            if options.isEmpty { Text("No projects found").padding(8) }
            if let onCreate {
                Divider()
                Button(action: onCreate) {
                    Label(workspace.canCreateProject ? "Create a new project" : "Project limit reached", systemImage: "plus")
                        .foregroundStyle(KeepTheme.Focus.pine).padding(8)
                }
                .buttonStyle(.plain)
                .disabled(!workspace.canCreateProject)
            }
        }
    }
}

#Preview {
    ActiveTargetHeader(editor: FocusTaskEditor(), workspace: WorkspaceModel())
        .padding().background(KeepTheme.paper).preferredColorScheme(.light)
}

#Preview("No project") {
    let workspace = WorkspaceModel()
    workspace.selectProject(nil)
    return ActiveTargetHeader(editor: FocusTaskEditor(), workspace: workspace)
        .padding().background(KeepTheme.paper).preferredColorScheme(.light)
}
