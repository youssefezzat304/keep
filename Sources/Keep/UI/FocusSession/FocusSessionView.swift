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
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme
    @State private var taskEditor = FocusTaskEditor()

    var body: some View {
        let layout = isCompact ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        let taskWidth = max(330, minimumWidth * 0.35)
        let timerWidth = isCompact ? minimumWidth : minimumWidth - taskWidth
        let digitSize = min(218, timerWidth * 0.235, max(100, minimumHeight * 0.21))
        let playerHeight = max(160, minimumHeight * 0.31)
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
                    .frame(height: playerHeight)
            }
            .frame(maxWidth: .infinity, minHeight: minimumHeight)
            .background {
                MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: isActive)
                    .overlay {
                        Group {
                            if reduceTransparency || contrast == .increased {
                                KeepTheme.Focus.canvas
                            } else {
                                MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: false)
                                    .blur(radius: 24, opaque: true)
                                    .drawingGroup()
                                    .overlay(KeepTheme.Focus.canvas.opacity(scheme == .dark ? 0.55 : 0.44))
                            }
                        }
                        .mask {
                            LinearGradient(stops: [
                                .init(color: .black, location: 0.38),
                                .init(color: .black.opacity(0.96), location: 0.5),
                                .init(color: .black.opacity(0.8), location: 0.64),
                                .init(color: .black.opacity(0.33), location: 0.78),
                                .init(color: .clear, location: 0.94)
                            ], startPoint: .top, endPoint: .bottom)
                        }
                    }
                    .clipped()
                    .allowsHitTesting(false)
            }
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
