import SwiftUI

struct TimerWorkspaceCard: View {
    let workspace: WorkspaceModel
    var isCompact = false
    var digitSize: CGFloat = 160
    var beforeAction: () -> Void = {}
    var preferences: AppPreferences?

    var body: some View {
        VStack(spacing: isCompact ? 2 : 6) {
            panels
            CombinedTimerButton(workspace: workspace, beforeAction: beforeAction, isDocked: false)
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder private var panels: some View {
        if preferences?.showPomodoroTimer != false {
            PomodoroTimerPanel(workspace: workspace, digitSize: digitSize, beforeAction: beforeAction,
                showProgress: preferences?.showPomodoroProgress ?? true)
        }
        if preferences?.showFlowTimer != false {
            FlowTimerPanel(workspace: workspace, beforeAction: beforeAction, preferences: preferences)
        }
    }
}

#Preview {
    TimerWorkspaceCard(workspace: WorkspaceModel())
    .padding().frame(width: 900)
}
