import SwiftUI

struct TimesheetTimeCell: View {
    @Environment(\.dashboardScale) private var scale
    let seconds: TimeInterval
    let workspace: WorkspaceModel
    let project: FocusProject
    let day: TimesheetDay
    @Environment(\.colorScheme) private var scheme
    let canEdit: Bool
    private enum Destination: String, Identifiable {
        case entries, add
        var id: String { rawValue }
    }
    @State private var destination: Destination?
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    var body: some View {
        Button {
            let daily = TimesheetDayProjection(projectID: project.id, dayID: day.id, index: workspace.readIndex)
            destination = daily.isEmpty && workspace.canAddEntry(to: project, on: day) ? .add : .entries
        } label: {
            Text(TimesheetDuration.gridValue(seconds))
                .font(.system(size: 16 * scale, weight: .medium))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .foregroundStyle(ButterInk.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 40 * scale).contentShape(Rectangle())
                .background(isHovered ? Color.white.opacity(scheme == .dark ? 0.14 : 0.9) : .clear, in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isFocused || destination != nil ? ButterInk.ink : isHovered ? KeepTheme.Focus.secondary : .clear, lineWidth: isFocused || destination != nil ? 2 : 1)
                }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .keepMotion(KeepMotion.hover, value: isHovered)
        .focused($isFocused)
        .disabled(!canEdit)
        .accessibilityLabel("Edit \(project.name), \(day.label) \(day.number)")
        .accessibilityValue(seconds > 0 ? TimesheetDuration.clock(seconds) : "No time recorded")
        .help("View or add time entries for this day")
        .sheet(item: $destination) { selected in
            switch selected {
            case .entries:
                TimesheetDaySessions(workspace: workspace, project: project, day: day)
            case .add:
                CalendarEntryDialog(workspace: workspace, initialDate: day.date, initialProjectID: project.id)
            }
        }
    }
}
