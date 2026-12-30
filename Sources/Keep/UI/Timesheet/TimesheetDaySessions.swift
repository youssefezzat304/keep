import SwiftUI

extension WorkspaceModel {
    func canAddEntry(to project: FocusProject, on day: TimesheetDay) -> Bool {
        canTrack && day.id <= TaskDay.id(for: .now, calendar: calendar) &&
        (project.id == FocusProject.unassigned.id || projects.contains { $0.id == project.id })
    }
}

struct TimesheetDaySessions: View {
    let workspace: WorkspaceModel
    private let initialProject: FocusProject
    @State private var projectPath: [FocusProject] = []
    private var project: FocusProject { projectPath.last ?? initialProject }

    init(workspace: WorkspaceModel, project: FocusProject, day: TimesheetDay) {
        self.workspace = workspace
        self.initialProject = project
        self.day = day
    }

    let day: TimesheetDay
    @Environment(\.dismiss) private var dismiss
    @Environment(\.self) private var environment
    @State private var selection: Selection?

    private enum Selection: Identifiable {
        case session(RecordedSession), add
        var id: String {
            switch self {
            case .session(let session): "session/" + session.id
            case .add: "add"
            }
        }
    }

    var body: some View {
        let accent = project.labelColor(in: environment)
        let daily = TimesheetDayProjection(projectID: project.id, dayID: day.id, index: workspace.readIndex)
        VStack(alignment: .leading, spacing: 18) {
            header(total: daily.total, accent: accent)
            entries(daily, accent: accent)
                .keepMotion(KeepMotion.expand, value: daily.sessions.map(\.id))
            if abs(daily.adjustment) >= 0.5 {
                adjustment(daily.adjustment)
            }
            HStack {
                Button { selection = .add } label: { Label("Add entry", systemImage: "plus") }
                    .buttonStyle(WorkspaceGlassButton(primary: true, primaryColor: accent))
                    .disabled(!workspace.canAddEntry(to: project, on: day))
                Spacer()
                if let previous = projectPath.dropLast().last ?? (projectPath.isEmpty ? nil : initialProject) {
                    Button { projectPath.removeLast() } label: { Label("Back", systemImage: "chevron.left") }
                        .buttonStyle(WorkspaceGlassButton()).help("Back to \(previous.name)")
                        .accessibilityLabel("Back to \(previous.name)")
                }
                Button("Done") { dismiss() }
                    .buttonStyle(WorkspaceGlassButton()).keyboardShortcut(.cancelAction)
            }
        }
        .padding(24).frame(width: 460)
        .keepSlide(projectPath.count)
        .workspacePresentation()
        .sheet(item: $selection) { selected in
            switch selected {
            case .session(let session): CalendarSessionDetail(workspace: workspace, selectedSession: session)
            case .add: CalendarEntryDialog(workspace: workspace, initialDate: day.date, initialProjectID: project.id)
            }
        }
    }

    private func header(total: Double, accent: Color) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 9) {
                    Image(systemName: "folder").font(.system(size: 21, weight: .medium))
                        .foregroundStyle(accent).accessibilityHidden(true)
                    Text(project.name).font(.system(size: 23, weight: .semibold))
                        .lineLimit(2).help(project.name)
                }
                Text(day.date, format: Date.FormatStyle(date: .complete, time: .omitted, calendar: workspace.calendar, timeZone: workspace.calendar.timeZone))
                    .font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                Text(TimesheetDuration.clock(total)).font(.system(size: 28, weight: .light)).monospacedDigit()
                Text("Day total").font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            }.fixedSize().accessibilityElement(children: .combine)
        }
    }

    private func entries(_ daily: TimesheetDayProjection, accent: Color) -> some View {
        let sessions = daily.sessions
        let items = daily.timeline
        return VStack(alignment: .leading, spacing: 0) {
            Text("\(sessions.count) \(sessions.count == 1 ? "entry" : "entries")")
                .font(.system(size: 13, weight: .medium)).foregroundStyle(KeepTheme.Focus.secondary)
                .padding(.bottom, 8)
            Divider()
            if sessions.isEmpty {
                Text("No recorded entries for this day.")
                    .font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary).padding(.vertical, 16)
            } else {
                DayTimeline(accent: accent, items: items, entryCount: sessions.count, edit: { selection = .session($0) },
                            openProject: { projectPath.append($0) })
                    .id(project.id)
            }
            Divider()
        }
    }

    private func adjustment(_ seconds: Double) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("Saved untimed adjustment")
                Spacer()
                Text((seconds < 0 ? "−" : "+") + TimesheetDuration.clock(abs(seconds))).monospacedDigit()
            }.font(.system(size: 13, weight: .medium))
            Text("Included in the day total without a start or end time.")
                .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
        }
    }
}
