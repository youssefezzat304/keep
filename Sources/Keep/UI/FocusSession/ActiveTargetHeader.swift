import SwiftUI

struct ActiveTargetHeader: View {
    @Bindable var editor: FocusTaskEditor
    let workspace: WorkspaceModel
    var isCompact = false
    @Environment(\.self) private var environment
    @State private var showsProjectPicker = false
    @State private var showsProjectCreation = false
    @State private var showsTaskPicker = false
    @State private var projectButtonHovered = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case project, task
    }

    private var selectedProject: FocusProject? { workspace.selectedProject }
    private var projectColor: Color { selectedProject?.labelColor(in: environment) ?? KeepTheme.Focus.secondary }

    var body: some View {
        targetField
            .foregroundStyle(KeepTheme.Focus.ink)
            .onChange(of: focusedField) { _, field in
                if editor.isEditing && field != .task && !showsTaskPicker { finishEditing() }
            }
            .onChange(of: editor.isEditing) { _, editing in
                if !editing { showsTaskPicker = false; focusedField = nil }
            }
            .onChange(of: showsTaskPicker) { _, presented in
                if !presented && !finishEditing() { editor.cancel() }
            }
            .onDisappear { finishEditing() }
            .sheet(isPresented: $showsProjectCreation, onDismiss: { focusedField = nil }) {
                ProjectEditorDialog(usedColors: Set(workspace.projects.map(\.accent))) { name, accent, rate in
                    let project = try workspace.createProject(name: name, accent: accent, hourlyRate: rate)
                    workspace.selectProject(project)
                }
            }
    }

    @discardableResult
    private func finishEditing() -> Bool {
        guard editor.commit(to: workspace) else { return false }
        focusedField = nil
        return true
    }

    private var targetField: some View {
        VStack(spacing: 14) {
            Button { finishEditing(); showsProjectPicker = true } label: {
                HStack(spacing: 9) {
                    Image(systemName: "folder").foregroundStyle(projectColor)
                    Text(selectedProject?.name ?? "No project").lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption)
                }
                .font(.system(size: 16, weight: .medium))
                .padding(6)
                .background(projectButtonHovered ? KeepTheme.Focus.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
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
            .popover(isPresented: $showsProjectPicker) {
                ProjectPicker(projects: workspace.projects, selectedProject: selectedProject, onCreate: workspace.canCreateProject ? {
                    showsProjectPicker = false
                    showsProjectCreation = true
                } : nil) { project in
                    workspace.selectProject(project)
                    showsProjectPicker = false
                    focusedField = nil
                }
                .onExitCommand { showsProjectPicker = false }
            }

            Button {
                showsTaskPicker = true
                editor.begin(in: workspace)
            } label: {
                Text(workspace.activeTaskName.isEmpty ? "Choose a task" : workspace.activeTaskName)
                    .font(.system(size: isCompact ? 23 : 28, weight: .medium))
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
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
            .popover(isPresented: $showsTaskPicker, arrowEdge: .bottom) {
                TaskSuggestionPicker(editor: editor, workspace: workspace, onSubmit: {
                    guard finishEditing() else { return }
                    showsTaskPicker = false
                }, onSelect: { activity in
                    editor.cancel()
                    workspace.selectTask(activity)
                    showsTaskPicker = false
                }, onCancel: {
                    editor.cancel()
                    showsTaskPicker = false
                })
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
