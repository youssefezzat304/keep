import SwiftUI

struct ProjectDeletionDialog: View {
    let project: FocusProject
    let canDelete: Bool
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Remove from project list?").font(KeepTheme.headingFont(size: 27))
            Text("\(project.name)")
                .font(.system(size: 15, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
            Text("Recorded time stays in Timesheet and Calendar. If this project is selected, running timers continue under No project.")
                .font(.system(size: 13)).foregroundStyle(KeepTheme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(KeepButtonStyle(emphasis: .quiet))
                    .keyboardShortcut(.cancelAction)
                Button("Remove from project list", role: .destructive) { onDelete(); dismiss() }
                    .buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .disabled(!canDelete)
            }
        }
        .padding(24).frame(width: 460)
        .foregroundStyle(KeepTheme.ink).background(KeepTheme.paper)
    }
}
