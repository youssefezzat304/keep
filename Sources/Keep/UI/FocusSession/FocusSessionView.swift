import SwiftUI

struct FocusSessionView: View {
    @Bindable var workspace: WorkspaceModel
    var music = MusicPlayerModel()
    var tasks = DailyTaskStore()
    var preferences = AppPreferences()
    var wallpapers = WallpaperLibrary()
    var isCompact = false
    var isActive = true
    var minimumWidth: CGFloat = 1000
    var minimumHeight: CGFloat = 0
    var onEnterZen: (() -> Void)? = nil
    @State private var taskEditor = FocusTaskEditor()

    var body: some View {
        let layout = isCompact ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        let taskWidth = max(330, minimumWidth * 0.35)
        let timerWidth = isCompact ? minimumWidth : minimumWidth - taskWidth
        let digitSize = min(218, timerWidth * 0.235, max(100, minimumHeight * 0.21))
        layout {
            VStack(spacing: 0) {
                Spacer(minLength: 24)
                ActiveTargetHeader(editor: taskEditor, workspace: workspace, isCompact: isCompact)
                    .padding(.horizontal, 22)
                Spacer(minLength: 14)
                TimerWorkspaceCard(workspace: workspace, isCompact: isCompact, digitSize: digitSize,
                    beforeAction: { taskEditor.commit(to: workspace) }, preferences: preferences)
                MusicPlayerCard(player: music, preferences: preferences, wallpapers: wallpapers,
                    onEnterZen: onEnterZen.map { enter in { taskEditor.commit(to: workspace); enter() } },
                    wallpaperIsActive: isActive, inFocus: true)
                    .frame(height: max(160, minimumHeight * 0.31))
            }
            .frame(maxWidth: .infinity, minHeight: minimumHeight)
            Divider()
            taskList
                .frame(width: isCompact ? nil : taskWidth,
                       height: isCompact ? 450 : max(520, minimumHeight), alignment: .top)
        }
        .background(KeepTheme.Focus.canvas)
        .foregroundStyle(KeepTheme.Focus.ink)
        .tint(KeepTheme.Focus.pine)
        .onChange(of: isActive) { _, active in
            if !active { taskEditor.commit(to: workspace) }
        }
    }

    private var taskList: some View {
        TasksCard(store: tasks, today: workspace.today, canStartTimer: workspace.canTrack, workspace: workspace) { task, timers in
            taskEditor.commit(to: workspace)
            workspace.startTask(task, on: TaskDay.id(for: workspace.today, calendar: tasks.calendar), timers: timers)
        }
    }
}

#Preview {
    FocusSessionView(workspace: WorkspaceModel())
        .padding().frame(width: 950).background(KeepTheme.paper)
}
