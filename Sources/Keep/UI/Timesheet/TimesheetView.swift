import SwiftUI

struct TimesheetView: View {
    let workspace: WorkspaceModel
    let week: TimesheetWeek
    let projection: WeeklyProjection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimesheetTable(workspace: workspace, week: week, projection: projection)

            if let removal = workspace.lastTimesheetRemoval {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let start = removal.dayIDs.first, let end = removal.dayIDs.last {
                            Text("Removed \(removal.project.name)’s row for \(start) – \(end).")
                        }
                        if workspace.isRecording(), (workspace.selectedProject ?? .unassigned).id == removal.project.id,
                           removal.dayIDs.contains(TimesheetWeek.dayID(for: workspace.today, calendar: workspace.calendar)) {
                            Text("Running timers continue recording new time.")
                                .foregroundStyle(KeepTheme.Focus.secondary)
                        }
                    }
                    Spacer(minLength: 8)
                    Button("Undo") { workspace.undoTimesheetRemoval() }
                        .disabled(!workspace.canTrack)
                }
                .font(.system(size: 12))
                .padding(12)
                .background(KeepTheme.Focus.canvas, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityElement(children: .contain)
                .transition(.offset(y: 10).combined(with: .opacity))
            }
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
