import SwiftUI

struct FocusTimerCard: View {
    let timer: FocusTimer
    var digitSize: CGFloat = 160
    var compactFlow = false
    var canPlay = true
    var flowOverrides = false
    let onPlay: () -> Void
    let onStop: () -> Void
    let onReset: () -> Void
    let onBreak: () -> Void
    var pomodoroSettings: PomodoroSettings = .defaults
    var onSettings: ((PomodoroSettings) -> Bool)? = nil
    var pomodoroPresets: [PomodoroPreset] = []
    var onSavePreset: ((String, PomodoroSettings) throws -> Void)? = nil
    var onRemovePreset: ((UUID) throws -> Void)? = nil
    var showPomodoroProgress = true
    var flowReminderMinutes: Int?
    var onFlowReminder: ((Int?) -> Bool)?
    var canConfigureReminders = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsSettings = false
    @State private var showsReminder = false
    @FocusState private var breakFocused: Bool

    private var isPomodoro: Bool { timer.mode == .pomodoro }
    private var isBreak: Bool { isPomodoro && timer.interval == .rest }

    var body: some View {
        TimelineView(.animation(minimumInterval: isPomodoro && !reduceMotion ? 0.25 : 1, paused: timer.phase() != .running)) { _ in
            let instant = ContinuousClock.now
            let phase = timer.phase(at: instant)
            if compactFlow {
                HStack(spacing: 10) {
                    Text("Flow")
                    readout(at: instant, size: 15)
                    playButton(phase)
                    if phase != .idle { resetButton(phase) }
                    settings
                }
                .font(.system(size: 14))
                .foregroundStyle(KeepTheme.Focus.secondary)
            } else {
                VStack(spacing: 10) {
                    readout(at: instant, size: isPomodoro ? digitSize : 108)
                        .padding(.horizontal, 12)
                    if isPomodoro && showPomodoroProgress {
                        ticks(timer.elapsed(at: instant) / timer.intervalDuration)
                    }
                    Text(caption(phase)).font(.system(size: 14)).foregroundStyle(KeepTheme.Focus.secondary)
                    HStack(spacing: 14) {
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

    private func readout(at instant: ContinuousClock.Instant, size: CGFloat) -> some View {
        Text(timer.display(at: instant))
            .font(.system(size: size, weight: compactFlow ? .regular : .ultraLight))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
            .accessibilityLabel(isBreak ? "Break time remaining" : isPomodoro ? "Pomodoro time remaining" : "Flow time elapsed")
            .accessibilityValue(timer.display(at: instant))
    }

    private func ticks(_ fraction: Double) -> some View {
        let marker = Int((min(1, max(0, fraction)) * 48).rounded())
        return HStack(spacing: 0) {
            ForEach(0...48, id: \.self) { index in
                Rectangle()
                    .fill(index <= marker ? KeepTheme.Focus.pine : KeepTheme.Focus.secondary.opacity(0.3))
                    .frame(width: index == marker ? 3 : 1.5, height: index == marker ? 23 : 12)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: digitSize * 3.2).padding(.horizontal, 30)
        .accessibilityHidden(true)
    }

    private func caption(_ phase: FocusTimer.Phase) -> String {
        if isBreak || phase == .completed { return status(for: phase) }
        let total = timer.iterationsBeforeLongBreak
        let cycle = min(total, timer.completedFocusIntervals + 1)
        let title = isPomodoro ? "Pomodoro · \(cycle) of \(total)" : "Flow · No limit"
        if phase == .stopped { return title + " · Paused" }
        if isPomodoro && flowOverrides && phase == .running { return title + " · Flow is counting this time" }
        return title
    }

    private var settings: some View {
        Button {
            if isPomodoro { showsSettings = true } else { showsReminder = true }
        } label: {
            timerIcon
        }
        .buttonStyle(.plain)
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
                if !compactFlow { Text(title) }
            }
            .font(.system(size: compactFlow ? 13 : 16, weight: .medium))
            .frame(width: compactFlow ? 30 : 156, height: compactFlow ? 30 : 40)
            .foregroundStyle(compactFlow ? KeepTheme.Focus.secondary : KeepTheme.Focus.onPine)
            .background(compactFlow ? .clear : KeepTheme.Focus.pine, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canPlay)
        .accessibilityLabel(phase == .completed ? "Start a new Pomodoro focus interval" : "\(title) \(isBreak ? "Pomodoro break" : isPomodoro ? "Pomodoro" : "flow timer")")
        .help(phase == .running ? "Pause and keep the current time" : title)
    }

    private func resetButton(_ phase: FocusTimer.Phase) -> some View {
        Button(action: onReset) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: compactFlow ? 14 : 18))
                .frame(width: compactFlow ? 30 : 40, height: compactFlow ? 30 : 40)
        }
        .buttonStyle(.plain)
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
        Image(systemName: isBreak ? "cup.and.saucer" : isPomodoro ? "timer" : flowReminderMinutes == nil ? "leaf" : "bell")
            .font(.system(size: compactFlow ? 14 : 18, weight: .regular))
            .frame(width: compactFlow ? 30 : 40, height: compactFlow ? 30 : 40)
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
