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
            TimerControlsCard(workspace: workspace, beforeAction: beforeAction, preferences: preferences)
        }
        .padding(.horizontal, 16)
    }
}

struct TimerControlsCard: View {
    let workspace: WorkspaceModel
    let beforeAction: () -> Void
    let preferences: AppPreferences?
    var inMenu = false

    var body: some View {
        let pomodoro = preferences?.showPomodoroTimer != false
        let flow = preferences?.showFlowTimer != false
        VStack(spacing: inMenu ? 9 : 12) {
            if pomodoro {
                PomodoroTimerPanel(workspace: workspace, beforeAction: beforeAction, showsDigits: inMenu)
            }
            if pomodoro && flow { Divider() }
            if flow {
                FlowTimerPanel(workspace: workspace, beforeAction: beforeAction, preferences: preferences, showsDigits: inMenu)
            }
            if !inMenu || (pomodoro && flow) {
                CombinedTimerButton(workspace: workspace, beforeAction: beforeAction, isDocked: false)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, inMenu ? 13 : 16)
        .frame(width: inMenu ? 348 : 324)
        .background { WorkspaceGlass(radius: 26, tintOpacity: inMenu ? 0.14 : 0.32) }
        .background {
            if !inMenu { RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.thinMaterial) }
        }
    }
}

#Preview {
    TimerWorkspaceCard(workspace: WorkspaceModel())
    .padding().frame(width: 900)
}
