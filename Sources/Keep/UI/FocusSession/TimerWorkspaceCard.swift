import SwiftUI

extension WorkspaceModel {
    func visiblePrimaryTimer(_ preferences: AppPreferences?) -> FocusTimer.Mode {
        if preferences?.showFlowTimer == false { return .pomodoro }
        if preferences?.showPomodoroTimer == false { return .flow }
        return primaryTimer
    }
}

struct TimerWorkspaceCard: View {
    let workspace: WorkspaceModel
    var isCompact = false
    var digitSize: CGFloat = 160
    var beforeAction: () -> Void = {}
    var preferences: AppPreferences?

    var body: some View {
        let pomodoro = preferences?.showPomodoroTimer != false
        let flow = preferences?.showFlowTimer != false
        let main = workspace.visiblePrimaryTimer(preferences)
        VStack(spacing: isCompact ? 12 : 18) {
            if pomodoro || flow {
                TimerDisplay(timer: main == .pomodoro ? workspace.pomodoro : workspace.flow,
                             digitSize: digitSize,
                             showProgress: preferences?.showPomodoroProgress ?? true,
                             progressTimer: pomodoro ? workspace.pomodoro : nil,
                             dimProgress: workspace.soleRunningTimer == .flow)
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
            let flowFirst = workspace.visiblePrimaryTimer(preferences) == .flow
            if flowFirst { flowPanel(compact: false) }
            if flowFirst && pomodoro { Divider() }
            if pomodoro {
                PomodoroTimerPanel(workspace: workspace, beforeAction: beforeAction, showsDigits: inMenu, compact: flowFirst)
            }
            if flow && !flowFirst {
                Divider()
                flowPanel(compact: true)
            }
            if !inMenu || (pomodoro && flow) {
                HStack(spacing: 8) {
                    CombinedTimerButton(workspace: workspace, beforeAction: beforeAction, isDocked: false)
                    if pomodoro && flow {
                        let label = flowFirst ? "Make Pomodoro the main timer" : "Make Flow the main timer"
                        Button(action: workspace.swapPrimaryTimer) { Image(systemName: "arrow.up.arrow.down") }
                            .buttonStyle(KeepButtonStyle(cornerRadius: 12, animatesFeedback: false))
                            .accessibilityLabel(label)
                            .help(label)
                    }
                }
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

    private func flowPanel(compact: Bool) -> some View {
        FlowTimerPanel(workspace: workspace, beforeAction: beforeAction, preferences: preferences,
                       showsDigits: inMenu, compact: compact)
    }
}

#Preview {
    TimerWorkspaceCard(workspace: WorkspaceModel())
    .padding().frame(width: 900)
}
