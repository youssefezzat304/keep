import SwiftUI

struct TimerVisibility {
    let pomodoro: Bool
    let flow: Bool
    var both: Bool { pomodoro && flow }

    init(_ preferences: AppPreferences?) {
        pomodoro = preferences?.showPomodoroTimer != false
        flow = preferences?.showFlowTimer != false
    }

    func primary(_ preferred: FocusTimer.Mode) -> FocusTimer.Mode? {
        if both { return preferred }
        if flow { return .flow }
        return pomodoro ? .pomodoro : nil
    }

    var taskOptions: [WorkspaceModel.TaskTimers] {
        if both { return WorkspaceModel.TaskTimers.allCases }
        if flow { return [.flow] }
        return pomodoro ? [.focus] : []
    }
}

extension WorkspaceModel {
    func visiblePrimaryTimer(_ preferences: AppPreferences?) -> FocusTimer.Mode? {
        TimerVisibility(preferences).primary(primaryTimer)
    }
}

/// A hidden clock can still run. Its compact action only pauses that clock.
struct TimerControlsState {
    let visible: TimerVisibility
    let primary: FocusTimer.Mode?
    let bothRunning: Bool
    let hiddenPomodoro: Bool
    let hiddenFlow: Bool
    let isBreak: Bool
    var showsControls: Bool { primary != nil || hiddenPomodoro || hiddenFlow }
    var showsCombined: Bool { visible.both || bothRunning }

    init(_ workspace: WorkspaceModel, preferences: AppPreferences?) {
        let instant = workspace.displayInstant
        visible = TimerVisibility(preferences)
        primary = visible.primary(workspace.primaryTimer)
        bothRunning = workspace.bothTimersRunning(at: instant)
        isBreak = workspace.pomodoro.interval == .rest
        hiddenPomodoro = !visible.pomodoro && workspace.pomodoro.phase(at: instant) == .running
        hiddenFlow = !visible.flow && workspace.recordingSource(at: instant) == .flow
    }
}

struct TimerWorkspaceCard: View {
    let workspace: WorkspaceModel
    var isCompact = false
    var digitSize: CGFloat = 160
    var editor = FocusTaskEditor()
    var preferences: AppPreferences?

    var body: some View {
        let controls = TimerControlsState(workspace, preferences: preferences)
        VStack(spacing: isCompact ? 12 : min(64, digitSize * 0.21)) {
            if let main = controls.primary {
                TimerDisplay(timer: main == .pomodoro ? workspace.pomodoro : workspace.flow,
                             digitSize: digitSize,
                             showProgress: preferences?.showPomodoroProgress ?? true,
                             progressTimer: controls.visible.pomodoro ? workspace.pomodoro : nil,
                             dimProgress: workspace.soleRunningTimer == .flow)
            }
            if controls.showsControls {
                TimerControlsCard(workspace: workspace, editor: editor, preferences: preferences, controls: controls)
            } else {
                Text("Timers hidden · Show them in Settings → Timers")
                    .font(.callout).foregroundStyle(KeepTheme.Focus.ink)
                    .padding().inkPanel(ButterInk.paper)
            }
        }
        .padding(.horizontal, 16)
        .environment(\.usesInkControls, true)
    }
}

struct TimerControlsCard: View {
    let workspace: WorkspaceModel
    let editor: FocusTaskEditor
    let preferences: AppPreferences?
    let controls: TimerControlsState
    var inMenu = false

    var body: some View {
        let pomodoro = controls.visible.pomodoro
        let flow = controls.visible.flow
        VStack(spacing: inMenu ? 9 : 12) {
            let flowFirst = controls.primary == .flow
            if controls.bothRunning {
                Text(controls.isBreak ? "Pomodoro break · Flow is still recording" : "Flow is recording · Overlap counts once")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(KeepTheme.Focus.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if controls.hiddenFlow {
                pauseHidden(.flow, title: controls.bothRunning ? "Pause Flow" : "Flow is recording · Pause")
            }
            if controls.hiddenPomodoro {
                pauseHidden(.pomodoro, title: controls.isBreak ? "Pause Pomodoro break" :
                    controls.bothRunning ? "Pause Pomodoro" : "Pomodoro is recording · Pause")
            }
            if flowFirst { flowPanel(compact: false) }
            if flowFirst && pomodoro { separator }
            if pomodoro {
                PomodoroTimerPanel(workspace: workspace, editor: editor, showsDigits: inMenu, compact: flowFirst)
            }
            if flow && !flowFirst {
                separator
                flowPanel(compact: true)
            }
            if controls.showsCombined {
                HStack(spacing: 8) {
                    CombinedTimerButton(workspace: workspace, bothRunning: controls.bothRunning, editor: editor, isDocked: false)
                    if pomodoro && flow {
                        let label = flowFirst ? "Make Pomodoro the main timer" : "Make Flow the main timer"
                        Button(action: workspace.swapPrimaryTimer) { Image(systemName: "arrow.up.arrow.down") }
                            .modifier(WorkspaceTimerStyle())
                            .accessibilityLabel(label)
                            .help(label)
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, inMenu ? 13 : 16)
        .frame(width: inMenu ? 348 : 346)
        .background {
            if inMenu { WorkspaceGlass(radius: 26, tintOpacity: 0.14) }
            else { Color.clear.inkPanel(ButterInk.paper, radius: 21, depth: 5) }
        }
    }

    @ViewBuilder private var separator: some View {
        if inMenu { Divider() } else { ButterInk.ink.frame(height: 1.5) }
    }

    private func pauseHidden(_ mode: FocusTimer.Mode, title: String) -> some View {
        Button {
            workspace.stop(mode)
        } label: {
            Label(title, systemImage: "pause.fill")
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
        }
        .modifier(WorkspaceTimerStyle(primary: true))
        .disabled(!workspace.canTrack)
    }

    private func flowPanel(compact: Bool) -> some View {
        FlowTimerPanel(workspace: workspace, editor: editor, preferences: preferences,
                       showsDigits: inMenu, compact: compact)
    }
}

#Preview {
    TimerWorkspaceCard(workspace: WorkspaceModel())
    .padding().frame(width: 900)
}

extension EnvironmentValues {
    @Entry var usesInkControls = false
}

struct WorkspaceTimerStyle: ViewModifier {
    @Environment(\.usesInkControls) private var ink
    var primary = false

    func body(content: Content) -> some View {
        if ink {
            content.buttonStyle(InkButtonStyle(primary: primary))
        } else {
            content.buttonStyle(KeepButtonStyle(emphasis: primary ? .primary : .secondary, cornerRadius: 12, animatesFeedback: false))
        }
    }
}
