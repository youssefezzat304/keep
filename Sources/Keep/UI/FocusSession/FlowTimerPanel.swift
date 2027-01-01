import SwiftUI

struct FlowTimerPanel: View {
    let workspace: WorkspaceModel
    var editor = FocusTaskEditor()
    var preferences: AppPreferences?

    var showsDigits = false
    var compact = false

    var body: some View {
        FocusTimerCard(
            timer: workspace.flow, compact: compact,
            showsDigits: showsDigits, canPlay: workspace.canTrack,
            onPlay: { editor.start(.flow, in: workspace) },
            onStop: { workspace.stop(.flow) },
            onReset: { workspace.reset(.flow) },
            onBreak: { workspace.startBreak() },
            flowReminderMinutes: preferences?.flowReminderMinutes,
            onFlowReminder: preferences.map { preferences in { preferences.setFlowReminder(minutes: $0) } },
            canConfigureReminders: preferences?.canEdit ?? false
        )
    }
}

#Preview {
    FlowTimerPanel(workspace: WorkspaceModel())
        .padding().frame(width: 450)
}
