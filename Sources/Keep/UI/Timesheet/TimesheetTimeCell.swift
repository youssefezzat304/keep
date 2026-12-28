import SwiftUI

struct TimesheetTimeCell: View {
    let seconds: TimeInterval
    let workspace: WorkspaceModel
    let project: FocusProject
    let day: TimesheetDay
    let color: Color
    let canEdit: Bool
    @State private var isEditing = false
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    var body: some View {
        Button { isEditing = true } label: {
            Text(TimesheetDuration.gridValue(seconds))
                .font(.system(size: 15))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .foregroundStyle(seconds > 0 ? KeepTheme.Focus.ink : KeepTheme.Focus.secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40).contentShape(Rectangle())
                .background(isHovered ? color.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isFocused || isEditing ? KeepTheme.Focus.pine : isHovered ? KeepTheme.Focus.secondary : .clear, lineWidth: isFocused || isEditing ? 2 : 1)
                }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .focused($isFocused)
        .disabled(!canEdit)
        .accessibilityLabel("Edit \(project.name), \(day.label) \(day.number)")
        .accessibilityValue(seconds > 0 ? TimesheetDuration.clock(seconds) : "No time recorded")
        .help("View and edit the recorded Calendar blocks for this day")
        .sheet(isPresented: $isEditing) {
            TimesheetDaySessions(workspace: workspace, project: project, day: day)
        }
    }
}
