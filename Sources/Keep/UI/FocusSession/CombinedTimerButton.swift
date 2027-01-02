import SwiftUI

struct CombinedTimerButton: View {
    @Environment(\.usesInkControls) private var ink
    let workspace: WorkspaceModel
    let bothRunning: Bool
    var editor = FocusTaskEditor()
    var isDocked = true
    @FocusState private var isFocused: Bool

    var body: some View {
        let isBreak = workspace.pomodoro.interval == .rest

        Button {
            // A completion between rendering and clicking must never turn Pause into Start.
            if bothRunning {
                workspace.stopBothTimers()
            } else {
                editor.start(.both, in: workspace)
            }
        } label: {
            Label(bothRunning ? "Pause both" : isBreak ? "Start focus + flow" : "Start both",
                  systemImage: bothRunning ? "pause.fill" : "play.fill")
                .font(isDocked ? nil : .system(size: ink ? 18 : 15, weight: ink ? .heavy : .semibold))
                .foregroundStyle(ink ? ButterInk.ink : isDocked ? KeepTheme.Focus.onPine : KeepTheme.Focus.pine)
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
            content.modifier(WorkspaceTimerStyle())
        }
    }
}
