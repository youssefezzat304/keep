import SwiftUI

struct TimesheetView: View {
    let workspace: WorkspaceModel
    let week: TimesheetWeek
    let projection: WeeklyProjection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let removal = workspace.lastTimesheetRemoval {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let start = removal.dayIDs.first, let end = removal.dayIDs.last {
                            Text(removal.isEmpty ? "Removed the empty row for \(removal.project.name) (\(start) – \(end))." :
                                 "Cleared entries for \(removal.project.name) (\(start) – \(end)).")
                        }
                        if workspace.isRecording(), (workspace.selectedProject ?? .unassigned).id == removal.project.id,
                           removal.dayIDs.contains(TimesheetWeek.dayID(for: workspace.today, calendar: workspace.calendar)) {
                            Text("Running timers continue recording new time.")
                                .foregroundStyle(KeepTheme.Focus.secondary)
                        }
                    }
                    Spacer(minLength: 8)
                    Button("Undo") { workspace.undoTimesheetRemoval() }
                        .help("Restore the weekly row for \(removal.project.name)")
                        .accessibilityLabel("Undo removal of \(removal.project.name)’s weekly row")
                        .disabled(!workspace.canTrack)
                }
                .font(.system(size: 12))
                .padding(12)
                .background(KeepTheme.Focus.canvas, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityElement(children: .contain)
                .transition(.offset(y: 10).combined(with: .opacity))
            }
            TimesheetTable(workspace: workspace, week: week, projection: projection)
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .keepMotion(KeepMotion.expand, value: workspace.lastTimesheetRemoval != nil)
    }
}

#Preview {
    let workspace = TimesheetPreviewData.workspace()
    let week = TimesheetWeek(containing: .now)
    TimesheetView(workspace: workspace, week: week, projection: WeeklyProjection(days: week.dayIDs, index: workspace.readIndex))
        .padding(24).frame(width: 1000).background(KeepTheme.Focus.canvas)
}

struct ClearWeekDialog: View {
    let row: TimesheetRemoval
    let live: Bool
    let canClear: Bool
    var needsReview = false
    let cancel: () -> Void
    let confirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Clear this week’s entries?").font(KeepTheme.headingFont(size: 26))
            if needsReview {
                Text("The entries changed. Review the updated total before clearing.")
                    .foregroundStyle(KeepTheme.danger).fixedSize(horizontal: false, vertical: true)
            }
            Text(row.project.name).font(.headline).fixedSize(horizontal: false, vertical: true)
            if let start = row.dayIDs.first, let end = row.dayIDs.last {
                Text("\(start) – \(end)")
            }
            HStack {
                Text("Total  \(TimesheetDuration.clock(row.seconds))").monospacedDigit()
                Spacer()
                Text(row.sessions.count == 1 ? "1 session" : "\(row.sessions.count) sessions")
            }
            Text("This clears recorded sessions and manual adjustments for this week. Your project list won’t change.")
                .fixedSize(horizontal: false, vertical: true)
            if live {
                Text("This includes time through confirmation. The timer will keep recording new time.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button("Cancel", action: cancel)
                    .buttonStyle(KeepButtonStyle(emphasis: .quiet))
                    .keyboardShortcut(.cancelAction)
                Button("Clear entries", role: .destructive, action: confirm)
                    .buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .disabled(!canClear)
            }
        }
        .font(.system(size: 14))
        .padding(24).frame(width: 450)
        .foregroundStyle(KeepTheme.ink).background(KeepTheme.paper)
    }
}
