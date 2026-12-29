import SwiftUI

struct ProjectPicker: View {
    let projects: [FocusProject]
    let selectedProject: FocusProject?
    let onSelect: (FocusProject?) -> Void
    let onCreate: (() -> Void)?
    let showsCreation: Bool
    @Environment(\.self) private var environment
    @State private var search: String
    @FocusState private var searchFocused: Bool

    init(
        projects: [FocusProject],
        selectedProject: FocusProject?,
        initialSearch: String = "",
        showsCreation: Bool = true,
        onCreate: (() -> Void)? = nil,
        onSelect: @escaping (FocusProject?) -> Void
    ) {
        self.projects = projects
        self.selectedProject = selectedProject
        self.onSelect = onSelect
        self.onCreate = onCreate
        self.showsCreation = showsCreation
        _search = State(initialValue: initialSearch)
    }

    private var filteredProjects: [FocusProject] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty ? projects : projects.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(KeepTheme.Focus.secondary)
                    .accessibilityHidden(true)
                TextField("Search projects…", text: $search)
                    .font(.system(size: 14))
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .accessibilityLabel("Search projects")
                    .onSubmit {
                        if let project = filteredProjects.first { onSelect(project) }
                    }
                if !search.isEmpty {
                    Button { search = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(KeepTheme.Focus.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear project search")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background { GlassControlSurface(focused: searchFocused) }

            ScrollViewReader { scroll in
                KeepScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        projectOption(nil)

                        Text("Your projects")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KeepTheme.Focus.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 10)
                            .padding(.bottom, 4)

                        ForEach(filteredProjects) { project in
                            projectOption(project)
                        }

                        if filteredProjects.isEmpty {
                            VStack(spacing: 6) {
                                Text("No projects found")
                                    .font(.system(size: 14, weight: .medium))
                                Text("Try a different project name.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(KeepTheme.Focus.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        }
                    }
                }
                .onAppear { scroll.scrollTo(selectedProject?.id ?? "no-project", anchor: .center) }
            }
            .frame(maxHeight: 276)
            .fixedSize(horizontal: false, vertical: true)

            if showsCreation {
                Divider()
                Button { onCreate?() } label: {
                    Label(projects.filter { !$0.isHabitsProject }.count >= 30 ? "30-project limit reached" : "Create a new project", systemImage: "plus")
                        .foregroundStyle(KeepTheme.Focus.pine)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(KeepButtonStyle())
                .disabled(onCreate == nil)
            }
        }
        .padding(16)
        .frame(width: 340)
        .workspacePresentation()
        .onAppear { searchFocused = true }
    }

    private func projectOption(_ project: FocusProject?) -> some View {
        let optionID = project?.id ?? "no-project"
        let isSelected = selectedProject?.id == project?.id
        return Button { onSelect(project) } label: {
            HStack(spacing: 10) {
                Image(systemName: "folder")
                    .foregroundStyle(project?.labelColor(in: environment) ?? KeepTheme.Focus.secondary)
                    .accessibilityHidden(true)
                Text(project?.name ?? "No project")
                    .font(.system(size: 14, weight: isSelected ? .medium : .regular))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KeepTheme.Focus.pine)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeepButtonStyle(emphasis: isSelected ? .selected : .plain))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help(project?.name ?? "Work without a project")
        .id(optionID)
    }
}

#Preview {
    ProjectPicker(projects: FocusProject.defaults, selectedProject: FocusProject.defaults.first, onCreate: {}) { _ in }
}

#Preview("No matching projects") {
    ProjectPicker(projects: FocusProject.defaults, selectedProject: nil, initialSearch: "No match", onCreate: {}) { _ in }
}
