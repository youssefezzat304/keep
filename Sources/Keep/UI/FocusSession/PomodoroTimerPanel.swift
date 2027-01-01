import SwiftUI

struct PomodoroTimerPanel: View {
    let workspace: WorkspaceModel
    var editor = FocusTaskEditor()

    var showsDigits = false
    var compact = false

    var body: some View {
        VStack(spacing: 12) {
            FocusTimerCard(
                timer: workspace.pomodoro, compact: compact,
                showsDigits: showsDigits, canPlay: workspace.canTrack,
                onPlay: { editor.start(.focus, in: workspace) },
                onStop: { workspace.stop(.pomodoro) },
                onReset: { workspace.reset(.pomodoro) },
                onBreak: { workspace.startBreak() },
                pomodoroSettings: workspace.pomodoroSettings,
                onSettings: { return workspace.updatePomodoroSettings($0) },
                pomodoroPresets: workspace.pomodoroPresets,
                onSavePreset: { try workspace.savePomodoroPreset(name: $0, settings: $1) },
                onRemovePreset: { try workspace.removePomodoroPreset(id: $0) }
            )
            StopPomodoroSoundButton(workspace: workspace)
        }
    }
}

#Preview {
    PomodoroTimerPanel(workspace: WorkspaceModel())
        .padding().frame(width: 450)
}
