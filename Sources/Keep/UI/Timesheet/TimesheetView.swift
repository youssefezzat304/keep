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
                        Text("Removed \(removal.project.name)'s row.")
                        if workspace.isRecording(), (workspace.selectedProject ?? .unassigned).id == removal.project.id,
                           removal.entries.contains(where: { $0.dayID == TimesheetWeek.dayID(for: workspace.today, calendar: workspace.calendar) }) {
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
            }

            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .accessibilityHidden(true)
                Text("Click any time to edit its Calendar blocks")
                Spacer()
            }
            .font(.system(size: 11))
            .foregroundStyle(KeepTheme.Focus.secondary)
        }
        .foregroundStyle(KeepTheme.Focus.ink)
    }
}

#Preview {
    let workspace = TimesheetPreviewData.workspace()
    let week = TimesheetWeek(containing: .now)
    TimesheetView(workspace: workspace, week: week, projection: WeeklyProjection(days: week.dayIDs, index: workspace.readIndex))
        .padding(24).frame(width: 1000).background(KeepTheme.Focus.canvas)
}
