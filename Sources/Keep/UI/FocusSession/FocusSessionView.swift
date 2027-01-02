import SwiftUI

struct FocusSessionView: View {
    @Bindable var workspace: WorkspaceModel
    var tasks = DailyTaskStore()
    var preferences = AppPreferences()
    var wallpapers = WallpaperLibrary()
    var isCompact = false
    var isActive = true
    var minimumWidth: CGFloat = 1000
    var minimumHeight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sidebarCollapsed = false
    @State private var dismissSelector = 0
    @State private var taskEditor = FocusTaskEditor()

    var body: some View {
        let layout = isCompact ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        let taskWidth = max(330, minimumWidth * 0.35)
        let collapsed = !isCompact && sidebarCollapsed
        let timerWidth = isCompact || collapsed ? minimumWidth : minimumWidth - taskWidth
        let digitSize = min(258, timerWidth * 0.255, max(100, minimumHeight * 0.265))
        layout {
            VStack(spacing: 0) {
                // Reserve the same space regardless of the search results or active selector.
                Color.clear
                    .frame(height: max(178, min(310, minimumHeight * 0.25)))
                    .overlay(alignment: .bottom) {
                        ActiveTargetHeader(editor: taskEditor, workspace: workspace, isCompact: isCompact,
                                           dismissRequest: dismissSelector)
                            .padding(.horizontal, 48)
                            .padding(.vertical, 10)
                    }
                TimerWorkspaceCard(workspace: workspace, isCompact: isCompact, digitSize: digitSize,
                    editor: taskEditor, preferences: preferences)
                    .simultaneousGesture(TapGesture().onEnded {
                        if !taskEditor.isEditing { dismissSelector += 1 }
                    })
                Spacer(minLength: 24)
            }
            .frame(maxWidth: .infinity, minHeight: minimumHeight)
            .background {
                ButterInk.paper
                    .contentShape(Rectangle())
                    .onTapGesture { dismissSelector += 1 }
            }
            .overlay(alignment: .topTrailing) {
                if !isCompact {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            sidebarCollapsed.toggle()
                        }
                    } label: {
                        Image(systemName: "sidebar.right")
                            .font(.system(size: 16))
                    }
                    .buttonStyle(KeepButtonStyle(emphasis: .plain))
                    .accessibilityLabel(collapsed ? "Show tasks" : "Hide tasks")
                    .help(collapsed ? "Show tasks" : "Hide tasks")
                    .padding(12)
                }
            }
            if !collapsed { ButterInk.ink.frame(width: isCompact ? nil : 2, height: isCompact ? 2 : nil) }
            // Keep the selected day and unsaved task drafts while the sidebar is hidden.
            taskList
                .frame(width: isCompact ? nil : taskWidth,
                       height: isCompact ? 450 : max(520, minimumHeight), alignment: .top)
                .frame(width: collapsed ? 0 : nil, alignment: .leading)
                .clipped()
                .simultaneousGesture(TapGesture().onEnded { dismissSelector += 1 })
                .disabled(collapsed)
                .accessibilityHidden(collapsed)
        }
        .background(ButterInk.paper)
        .foregroundStyle(KeepTheme.Focus.ink)
        .tint(ButterInk.ink)
        .onChange(of: isActive) { _, active in
            if !active { dismissSelector += 1; taskEditor.commit(to: workspace) }
        }
    }

    private var taskList: some View {
        TasksCard(store: tasks, today: workspace.today, canStartTimer: workspace.canTrack,
                  workspace: workspace, timerOptions: TimerVisibility(preferences).taskOptions) { task, timers in
            taskEditor.cancel()
            workspace.startTask(task, on: TaskDay.id(for: workspace.today, calendar: tasks.calendar), timers: timers)
        }
    }
}

#Preview {
    FocusSessionView(workspace: WorkspaceModel())
        .padding().frame(width: 950).background(KeepTheme.paper)
}
