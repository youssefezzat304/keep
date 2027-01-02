import SwiftUI

struct FocusTimerCard: View {
    @Environment(\.usesInkControls) private var ink
    let timer: FocusTimer
    var compact = false
    var showsDigits = false
    var canPlay = true
    let onPlay: () -> Void
    let onStop: () -> Void
    let onReset: () -> Void
    let onBreak: () -> Void
    var pomodoroSettings: PomodoroSettings = .defaults
    var onSettings: ((PomodoroSettings) -> Bool)? = nil
    var pomodoroPresets: [PomodoroPreset] = []
    var onSavePreset: ((String, PomodoroSettings) throws -> Void)? = nil
    var onRemovePreset: ((UUID) throws -> Void)? = nil
    var flowReminderMinutes: Int?
    var onFlowReminder: ((Int?) -> Bool)?
    var canConfigureReminders = true
    @State private var showsSettings = false
    @State private var showsReminder = false
    @FocusState private var breakFocused: Bool

    private var isPomodoro: Bool { timer.mode == .pomodoro }
    private var isBreak: Bool { isPomodoro && timer.interval == .rest }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1, paused: timer.phase() != .running)) { _ in
            let instant = ContinuousClock.now
            let phase = timer.phase(at: instant)
            if compact {
                HStack(spacing: isPomodoro ? 6 : 10) {
                    Text(isBreak ? "Break" : isPomodoro ? "Pomodoro" : "Flow").fontWeight(.semibold).fixedSize()
                    TimerDigits(timer: timer, instant: instant, size: showsDigits ? 21 : 17, compact: true)
                    Spacer(minLength: 0)
                    playButton(phase)
                    if showsDigits || phase != .idle { resetButton(phase) }
                    if !showsDigits { settings }
                }
                .font(.system(size: 16))
                .foregroundStyle(KeepTheme.Focus.ink)
                if isPomodoro && !isBreak && phase == .completed {
                    breakControl(longBreakDue: timer.breakIsLong(at: instant),
                                 upcomingBreakDuration: timer.upcomingBreakDuration(at: instant))
                }
            } else {
                VStack(spacing: 10) {
                    Text(caption(phase))
                        .font(.system(size: ink ? 19 : 15, weight: ink ? .heavy : .semibold))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if showsDigits {
                        TimerDigits(timer: timer, instant: instant, size: 48)
                    }
                    HStack(spacing: 10) {
                        resetButton(phase)
                        playButton(phase)
                        settings
                    }
                    if isPomodoro && !isBreak && phase == .completed {
                        breakControl(longBreakDue: timer.breakIsLong(at: instant),
                                     upcomingBreakDuration: timer.upcomingBreakDuration(at: instant))
                    }
                }
                .foregroundStyle(KeepTheme.Focus.ink)
            }
        }
    }

    private func caption(_ phase: FocusTimer.Phase) -> String {
        if isBreak || phase == .completed { return status(for: phase) }
        let total = timer.iterationsBeforeLongBreak
        let cycle = min(total, timer.completedFocusIntervals + 1)
        let title = isPomodoro ? "Pomodoro · \(cycle) of \(total)" : "Flow · No limit"
        if phase == .stopped { return title + " · Paused" }
        return title
    }

    private var settings: some View {
        Button {
            if isPomodoro { showsSettings = true } else { showsReminder = true }
        } label: {
            timerIcon
        }
        .modifier(TimerStyleChoice(compact: compact))
        .disabled(isPomodoro ? !canPlay || onSettings == nil : !canConfigureReminders || onFlowReminder == nil)
        .accessibilityLabel(isPomodoro ? "Pomodoro settings" : "Flow reminder settings")
        .accessibilityValue(isPomodoro ? "\(minutes(timer.focusDuration)) minutes" : flowReminderMinutes.map { "Every \($0) minutes" } ?? "Off")
        .help(isPomodoro ? "Set focus and break durations" : "Set a reminder while Flow is running")
        .popover(isPresented: $showsSettings) {
            PomodoroSettingsPopover(settings: pomodoroSettings, presets: pomodoroPresets,
                onSavePreset: onSavePreset, onRemovePreset: onRemovePreset) { onSettings?($0) ?? false }
        }
        .popover(isPresented: $showsReminder) {
            FlowReminderPopover(minutes: flowReminderMinutes) { onFlowReminder?($0) ?? false }
        }
    }

    private func playButton(_ phase: FocusTimer.Phase) -> some View {
        let title = switch phase {
        case .running: "Pause"
        case .stopped: "Continue"
        case .completed: "Focus again"
        case .idle: "Play"
        }
        return Button {
            if phase == .running { onStop() } else { onPlay() }
        } label: {
            HStack {
                Image(systemName: phase == .running ? "pause.fill" : "play.fill")
                if !compact { Text(title) }
            }
            .font(.system(size: compact ? 13 : ink ? 20 : 16, weight: ink ? .heavy : .medium))
            .frame(width: compact ? 34 : 180, height: compact ? 34 : 42)
            .foregroundStyle(ink ? ButterInk.ink : compact ? KeepTheme.Focus.pine : KeepTheme.Focus.onPine)
            .background(compact || ink ? .clear : KeepTheme.Focus.pine, in: RoundedRectangle(cornerRadius: showsDigits ? 21 : 12))
            .contentShape(Rectangle())
        }
        .modifier(TimerStyleChoice(compact: compact, primary: !compact))
        .disabled(!canPlay)
        .accessibilityLabel(phase == .completed ? "Start a new Pomodoro focus interval" : "\(title) \(isBreak ? "Pomodoro break" : isPomodoro ? "Pomodoro" : "flow timer")")
        .help(phase == .running ? "Pause and keep the current time" : title)
    }

    private func resetButton(_ phase: FocusTimer.Phase) -> some View {
        Button(action: onReset) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: compact ? 14 : 18))
                .frame(width: compact ? 34 : 42, height: compact ? 34 : 42)
        }
        .modifier(TimerStyleChoice(compact: compact))
        .disabled(phase == .idle)
        .accessibilityLabel("Reset \(isPomodoro ? "Pomodoro" : "flow timer")")
        .help(isPomodoro ? "Reset the Pomodoro cycle using your saved focus duration" : "Reset elapsed time to zero")
    }

    private func breakControl(longBreakDue: Bool, upcomingBreakDuration: TimeInterval) -> some View {
        Button(action: onBreak) {
            Text("\(minutes(upcomingBreakDuration))m \(longBreakDue ? "long " : "")break")
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(KeepTheme.Focus.selection, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .focused($breakFocused)
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(breakFocused ? KeepTheme.Focus.pine : .clear, lineWidth: 2)
                .padding(-3)
        }
        .disabled(!canPlay)
        .accessibilityLabel("Start a \(minutes(upcomingBreakDuration))-minute \(longBreakDue ? "long" : "short") Pomodoro break")
        .help("Break time is not added to the Pomodoro timesheet")
    }

    private var timerIcon: some View {
        Image(systemName: isBreak ? "cup.and.saucer" : isPomodoro ? (showsDigits ? "gearshape" : "timer") : flowReminderMinutes == nil ? "leaf" : "bell")
            .font(.system(size: compact ? 14 : 18, weight: .regular))
            .frame(width: compact ? 34 : 42, height: compact ? 34 : 42)
    }

    private func minutes(_ duration: TimeInterval) -> Int { Int((duration / 60).rounded(.up)) }

    private func status(for phase: FocusTimer.Phase) -> String {
        if isBreak {
            let kind = timer.isLongBreak ? "Long break" : "Short break"
            if phase == .completed { return kind + " complete" }
            return kind + (phase == .stopped ? " paused" : "") + " · Not counted by Pomodoro"
        }
        return timer.nextBreakIsLong ? "Focus complete · Long break ready" : "Focus complete · Short break ready"
    }
}

private struct TimerDigits: View {
    @Environment(\.usesInkControls) private var ink
    let timer: FocusTimer
    let instant: ContinuousClock.Instant
    let size: CGFloat
    var compact = false

    var body: some View {
        let isPomodoro = timer.mode == .pomodoro
        let isBreak = isPomodoro && timer.interval == .rest
        Text(timer.display(at: instant))
            .font(.system(size: size, weight: ink ? .black : compact ? .regular : .ultraLight))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
            .accessibilityLabel(isBreak ? "Break time remaining" : isPomodoro ? "Pomodoro time remaining" : "Flow time elapsed")
            .accessibilityValue(timer.display(at: instant))
    }
}

struct TimerDisplay: View {
    @Environment(\.usesInkControls) private var ink
    let timer: FocusTimer
    let digitSize: CGFloat
    let showProgress: Bool
    var progressTimer: FocusTimer?
    var dimProgress = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let pomodoro = timer.mode == .pomodoro ? timer : progressTimer
        let tracking = showProgress && pomodoro?.phase() == .running
        TimelineView(.animation(minimumInterval: tracking && !reduceMotion ? 0.25 : 1,
                                paused: !tracking && timer.phase() != .running)) { _ in
            let instant = ContinuousClock.now
            VStack(spacing: 10) {
                TimerDigits(timer: timer, instant: instant, size: digitSize)
                    .padding(.horizontal, 12)
                if showProgress {
                    if let pomodoro, !dimProgress && (timer.mode == .pomodoro || tracking) {
                        ticks(pomodoro.elapsed(at: instant) / pomodoro.intervalDuration)
                    } else {
                        ticks(nil)
                    }
                }
            }
        }
        .foregroundStyle(KeepTheme.Focus.ink)
    }

    private func ticks(_ fraction: Double?) -> some View {
        let marker = fraction.map { Int((min(1, max(0, $0)) * 48).rounded()) } ?? -1
        return HStack(spacing: 0) {
            ForEach(0...48, id: \.self) { index in
                Rectangle()
                    .fill(index <= marker ? ButterInk.ink : ButterInk.ink.opacity(0.32))
                    .frame(width: index == marker ? 4 : 2.5, height: index == marker ? 23 : 12)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: digitSize * 2.7, minHeight: 23)
        .opacity(fraction == nil ? 0.65 : 1)
        .padding(.horizontal, 30)
        .accessibilityHidden(true)
    }
}

private struct TimerStyleChoice: ViewModifier {
    @Environment(\.usesInkControls) private var ink
    let compact: Bool
    var primary = false

    func body(content: Content) -> some View {
        if ink { content.buttonStyle(InkButtonStyle(primary: primary)) }
        else { content.buttonStyle(TimerControlStyle(compact: compact, primary: primary)) }
    }
}

private struct TimerControlStyle: ButtonStyle {
    let compact: Bool
    var primary = false
    @Environment(\.isFocused) private var focused
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(compact ? KeepTheme.Focus.pine : KeepTheme.Focus.ink)
            .background {
                if !primary {
                    Circle()
                        .fill(KeepTheme.Focus.canvas.opacity(hovered ? 0.94 : 0.65))
                        .overlay { Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1) }
                        .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: primary ? 14 : compact ? 17 : 21)
                    .strokeBorder(focused ? KeepTheme.Focus.pine : .clear, lineWidth: 2)
                    .padding(-3).allowsHitTesting(false)
            }
            .opacity(!enabled ? 0.5 : configuration.isPressed ? 0.7 : 1)
            .onHover { hovered = $0 }
    }
}
