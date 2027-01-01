import AppKit
import SwiftUI

/// Display refresh only; the workspace remains the single timing and recording owner.
struct MenuBarLabel {
    let workspace: WorkspaceModel
    let timer: MenuBarTimer
    var showFlowSeconds = true
    var showPomodoroProgress = true
    var showPomodoroTimer = true
    var showFlowTimer = true

    struct Readout: Equatable {
        let accessibilityValue: String
        let text: String?
        let progress: Double?
        let hiddenRecording: Bool
    }

    var readout: Readout {
        let instant = workspace.displayInstant
        let selection = Self.displayedTimer(preference: timer, pomodoro: workspace.pomodoro,
                                            flow: workspace.flow, showPomodoroTimer: showPomodoroTimer,
                                            showFlowTimer: showFlowTimer, at: instant)
        let selectedTimer: FocusTimer? = switch selection {
        case .pomodoro: workspace.pomodoro
        case .flow: workspace.flow
        case .none: nil
        }
        let description = selectedTimer.map {
            let title = selection == .pomodoro && $0.interval == .rest ? "Pomodoro break" : selection.title
            return "\(title) \(Self.display($0, showFlowSeconds: showFlowSeconds, at: instant))"
        } ?? "Open focus controls"
        let hiddenOwner: String? = switch workspace.recordingSource(at: instant) {
        case .flow where !showFlowTimer: "Flow"
        case .pomodoro where !showPomodoroTimer: "Pomodoro"
        default: nil
        }
        return Readout(accessibilityValue: hiddenOwner.map { "\($0) is recording · " + description } ?? description,
                       text: selectedTimer.map { Self.display($0, showFlowSeconds: showFlowSeconds, at: instant) },
                       progress: selection == .pomodoro && showPomodoroProgress
                           ? min(1, workspace.pomodoro.elapsed(at: instant) / workspace.pomodoro.intervalDuration) : nil,
                       hiddenRecording: hiddenOwner != nil)
    }

    /// Native status labels extract images/text, so render the perimeter into a
    /// small template image. macOS supplies the correct ink in either appearance.
    /// Called only when the workspace's readout changes, outside view composition.
    static func renderImage(text: String?, progress: Double?, hiddenRecording: Bool = false) -> NSImage? {
        let content = HStack(spacing: 4) {
            Image(systemName: "leaf.fill")
            if hiddenRecording { Image(systemName: "waveform") }
            if let text { Text(text).monospacedDigit() }
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.black)
        .padding(.horizontal, text == nil ? 0 : 8)
        .frame(height: 20)
        .overlay {
            if let progress {
                PomodoroProgressBorder(progress: progress, isRunning: false,
                                       cornerRadius: 10, lineWidth: 1, color: .black)
            }
        }
        .fixedSize()
        let renderer = ImageRenderer(content: content)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else { return nil }
        image.isTemplate = true
        return image
    }

    /// Only visible timers can appear; icon-only remains an explicit opt-out.
    static func displayedTimer(preference: MenuBarTimer, pomodoro: FocusTimer, flow: FocusTimer,
                               showPomodoroTimer: Bool = true, showFlowTimer: Bool = true,
                               at instant: ContinuousClock.Instant) -> MenuBarTimer {
        guard preference != .none else { return .none }
        if !showPomodoroTimer { return showFlowTimer ? .flow : .none }
        if !showFlowTimer { return .pomodoro }
        let pomodoroRunning = pomodoro.phase(at: instant) == .running
        let flowRunning = flow.phase(at: instant) == .running
        if pomodoroRunning != flowRunning { return pomodoroRunning ? .pomodoro : .flow }
        return preference
    }

    static func display(_ timer: FocusTimer, showFlowSeconds: Bool, at instant: ContinuousClock.Instant) -> String {
        guard timer.mode == .flow, !showFlowSeconds else { return timer.display(at: instant) }
        let seconds = timer.seconds(at: instant)
        return String(format: "%02d:%02d", seconds / 3600, seconds / 60 % 60)
    }

}
