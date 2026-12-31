import SwiftUI

struct DashboardProjectsView: View {
    let workspace: WorkspaceModel
    @Environment(\.self) private var environment
    @State private var editing: FocusProject?
    @State private var goalProject: FocusProject?
    @State private var deletion: FocusProject?

    private var projects: [FocusProject] {
        workspace.projects.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("PROJECT").font(.system(size: 12, weight: .medium)).tracking(1.2)
                .foregroundStyle(KeepTheme.Focus.secondary).padding(20)
            separator
            if projects.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("A fresh place to begin.").font(KeepTheme.headingFont(size: 24))
                    Text("Add a project to organize your next focus session.")
                        .font(.system(size: 14)).foregroundStyle(KeepTheme.secondaryInk)
                }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                KeepScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(projects) { project in
                            HStack(spacing: 12) {
                                Image(systemName: "folder").font(.system(size: 18)).foregroundStyle(project.labelColor(in: environment))
                                    .frame(width: 24).accessibilityHidden(true)
                                Text(project.name).font(.system(size: 16, weight: .medium))
                                    .lineLimit(1).help(project.name)
                                Spacer(minLength: 12)
                                projectActions(for: project)
                            }
                            .padding(.horizontal, 20).frame(height: 64)
                            separator
                        }
                    }
                }.accessibilityLabel("Projects")
            }
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .sheet(item: $editing) { project in
            ProjectEditorDialog(project: project, usedColors: Set(workspace.projects.map(\.accent))) { name, accent, rate in
                try workspace.updateProject(project, name: name, accent: accent, hourlyRate: rate)
            }
        }
        .sheet(item: $goalProject) { project in
            ProjectGoalsDialog(workspace: workspace, project: project)
        }
        .sheet(item: $deletion) { project in
            ProjectDeletionDialog(project: project, canDelete: workspace.canTrack) { workspace.deleteProject(project) }
        }
    }

    private func projectActions(for project: FocusProject) -> some View {
        let hasGoals = workspace.projectTargets[project.id] != nil
        return HStack(spacing: 8) {
            Button { goalProject = project } label: {
                Label {
                    Text(hasGoals ? "Goals" : "Set goals")
                } icon: {
                    Image(systemName: "target")
                        .foregroundStyle(hasGoals ? KeepTheme.Focus.pine : KeepTheme.Focus.secondary)
                }
                .frame(width: 86)
            }
            .accessibilityLabel("Weekly targets for \(project.name)")

            Button { editing = project } label: {
                Image(systemName: "pencil").frame(width: 10)
            }
            .accessibilityLabel("Edit project: \(project.name)")
            .help("Edit project")

            if !project.isHabitsProject {
                Button { deletion = project } label: {
                    Image(systemName: "trash").foregroundStyle(KeepTheme.danger).frame(width: 10)
                }
                .accessibilityLabel("Delete project: \(project.name)")
                .help("Delete project")
            } else {
                Color.clear.frame(width: 34, height: 34).accessibilityHidden(true)
            }
        }
        .buttonStyle(WorkspaceGlassButton())
        .fixedSize()
        .disabled(!workspace.canTrack)
    }

    private var separator: some View { Divider().allowsHitTesting(false) }
}

#Preview("Projects") {
    DashboardView(workspace: WorkspaceModel(), initialPage: .projects)
        .padding(24).frame(width: 1000, height: 820).background(KeepTheme.paper)
}
