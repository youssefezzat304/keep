import SwiftUI

struct TimerWorkspaceCard: View {
    let workspace: WorkspaceModel
    var isCompact = false
    var digitSize: CGFloat = 160
    var beforeAction: () -> Void = {}
    var preferences: AppPreferences?

    var body: some View {
        let pomodoro = preferences?.showPomodoroTimer != false
        let flow = preferences?.showFlowTimer != false
        VStack(spacing: isCompact ? 12 : 18) {
            if pomodoro || flow {
                TimerDisplay(timer: pomodoro ? workspace.pomodoro : workspace.flow,
                             digitSize: pomodoro ? digitSize : 108,
                             showProgress: pomodoro && (preferences?.showPomodoroProgress ?? true))
            }
            VStack(spacing: 12) {
                if pomodoro {
                    PomodoroTimerPanel(workspace: workspace, beforeAction: beforeAction)
                }
                if pomodoro && flow { Divider() }
                if flow {
                    FlowTimerPanel(workspace: workspace, beforeAction: beforeAction, preferences: preferences)
                }
                CombinedTimerButton(workspace: workspace, beforeAction: beforeAction, isDocked: false)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(width: 324)
            .background { WorkspaceGlass(radius: 26, tintOpacity: 0.32) }
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .padding(.horizontal, 16)
    }
}

#Preview {
    TimerWorkspaceCard(workspace: WorkspaceModel())
    .padding().frame(width: 900)
}
