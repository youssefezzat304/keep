import SwiftUI

struct CombinedTimerButton: View {
    let workspace: WorkspaceModel
    var beforeAction: () -> Void = {}
    var isDocked = true
    @FocusState private var isFocused: Bool

    var body: some View {
        let bothRunning = workspace.bothTimersRunning(at: workspace.displayInstant)
        let isBreak = workspace.pomodoro.interval == .rest

        Button {
            beforeAction()
            let instant = ContinuousClock.now
            if workspace.bothTimersRunning(at: instant) { workspace.stopBothTimers(at: instant) }
            else { workspace.startBothTimers(at: instant) }
        } label: {
            Label(bothRunning ? "Pause both" : isBreak ? "Start focus + flow" : "Start both",
                  systemImage: bothRunning ? "pause.fill" : "play.fill")
                .font(isDocked ? nil : .system(size: 15, weight: .semibold))
                .foregroundStyle(isDocked ? KeepTheme.Focus.onPine : KeepTheme.Focus.pine)
                .fixedSize()
                .frame(minWidth: isDocked ? 126 : nil, maxWidth: isDocked ? nil : .infinity)
                .contentShape(Rectangle())
        }
        .modifier(CombinedStyle(docked: isDocked))
        .focused($isFocused)
        .overlay {
            RoundedRectangle(cornerRadius: isDocked ? 21 : 13)
                .strokeBorder(isFocused ? KeepTheme.Focus.pine : .clear, lineWidth: 2)
                .padding(-3)
                .allowsHitTesting(false)
        }
        .disabled(!workspace.canTrack)
        .padding(isDocked ? 6 : 0)
        .background(isDocked ? KeepTheme.paper : .clear, in: Capsule())
        .accessibilityLabel(bothRunning ? "Pause both timers" : isBreak ? "End the Pomodoro break and start focus and flow" : "Start or resume both timers")
        .help(bothRunning ? "Pause both timers and keep their current time" : "Start or resume focus and flow without resetting running timers. Flow records overlapping time once.")
    }
}

private struct CombinedStyle: ViewModifier {
    let docked: Bool
    func body(content: Content) -> some View {
        if docked {
            content.buttonStyle(KeepButtonStyle(emphasis: .primary, cornerRadius: 18, animatesFeedback: false))
        } else {
            content.buttonStyle(KeepButtonStyle(cornerRadius: 12, animatesFeedback: false))
        }
    }
}
