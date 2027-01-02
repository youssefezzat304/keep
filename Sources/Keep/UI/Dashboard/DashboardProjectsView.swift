import SwiftUI

struct DashboardProjectsView: View {
    @Environment(\.dashboardScale) private var scale
    let workspace: WorkspaceModel
    @State private var editing: FocusProject?
    @State private var goalProject: FocusProject?
    @State private var deletion: FocusProject?

    private var projects: [FocusProject] {
        workspace.projects.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Project").font(.system(size: 20 * scale, weight: .heavy))
                .foregroundStyle(ButterInk.ink).padding(.horizontal, 12).padding(.bottom, 12)
            separator
            if projects.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("A fresh place to begin.").font(KeepTheme.headingFont(size: 24 * scale))
                    Text("Add a project to organize your next focus session.")
                        .font(.system(size: 14)).foregroundStyle(KeepTheme.secondaryInk)
                }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                KeepScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(projects) { project in
                            HStack(spacing: 12) {
                                DashboardFolder(project: project).font(.system(size: 24 * scale))
                                Text(project.name).font(.system(size: 20 * scale, weight: .heavy))
                                    .lineLimit(1).help(project.name)
                                Spacer(minLength: 12)
                                projectActions(for: project)
                            }
                            .padding(.horizontal, 12).frame(height: 66 * scale)
                            separator
                        }
                    }
                }.accessibilityLabel("Projects")
            }
        }
        .foregroundStyle(ButterInk.ink)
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
        return HStack(spacing: 14) {
            Button { goalProject = project } label: {
                Label {
                    Text(hasGoals ? "Goals" : "Set goals")
                } icon: {
                    Image(systemName: "target")
                }
                .frame(width: 132 * scale, height: 40 * scale)
            }
            .buttonStyle(InkButtonStyle(selected: hasGoals))
            .accessibilityLabel("Weekly targets for \(project.name)")

            Button { editing = project } label: {
                Image(systemName: "pencil").frame(width: 42 * scale, height: 40 * scale)
            }
            .accessibilityLabel("Edit project: \(project.name)")
            .help("Edit project")

            if !project.isHabitsProject {
                DashboardRowMenu(action: "Remove from project list…", project: project, removesProject: true) {
                    deletion = project
                }
                .frame(width: 42 * scale, height: 40 * scale)
                .inkPanel(ButterInk.paper, radius: 12)
            } else {
                Color.clear.frame(width: 42 * scale, height: 40 * scale).accessibilityHidden(true)
            }
        }
        .font(.system(size: 17 * scale, weight: .bold))
        .buttonStyle(InkButtonStyle())
        .fixedSize()
        .disabled(!workspace.canTrack)
    }

    private var separator: some View { ButterInk.ink.opacity(0.75).frame(height: 1).allowsHitTesting(false) }
}

#Preview("Projects") {
    DashboardView(workspace: WorkspaceModel(), initialPage: .projects)
        .padding(24).frame(width: 1000, height: 820).background(KeepTheme.paper)
}
