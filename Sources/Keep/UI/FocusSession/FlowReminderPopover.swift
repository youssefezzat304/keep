import SwiftUI

struct FlowReminderPopover: View {
    let onSave: (Int?) -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var enabled: Bool
    @State private var minutes: String
    @State private var saveError = false

    init(minutes: Int?, onSave: @escaping (Int?) -> Bool) {
        self.onSave = onSave
        _enabled = State(initialValue: minutes != nil)
        _minutes = State(initialValue: String(minutes ?? 60))
    }

    private var value: Int? { Int(minutes.trimmingCharacters(in: .whitespacesAndNewlines)) }
    private var isValid: Bool { !enabled || value.map { FlowReminderSchedule.minuteRange.contains($0) } == true }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Flow reminders").font(.system(size: 19, weight: .semibold))
                Text("Play a sound at regular intervals during Flow.")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            }
            Toggle(isOn: $enabled) {
                Text("Remind me during Flow").frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch).controlSize(.small)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Text("Every")
                    TextField("60", text: $minutes).modifier(KeepInputStyle()).frame(width: 78)
                        .accessibilityLabel("Flow reminder interval in minutes").onSubmit(save)
                    Text("minutes")
                }
                HStack(spacing: 8) {
                    ForEach([15, 30, 60, 90], id: \.self) { interval in
                        Button { minutes = String(interval) } label: {
                            Text("\(interval)m").frame(maxWidth: .infinity)
                        }
                            .buttonStyle(KeepButtonStyle(emphasis: value == interval ? .selected : .quiet))
                            .accessibilityAddTraits(value == interval ? .isSelected : [])
                            .accessibilityLabel("Remind me every \(interval) minutes")
                    }
                }
            }.disabled(!enabled)
            Text(isValid ? "Pausing Flow pauses the countdown. Changing the interval restarts it. Flow continues after each sound."
                         : "Enter a whole number from 1 to 1,440 minutes.")
                .font(.system(size: 12)).foregroundStyle(isValid ? KeepTheme.Focus.secondary : KeepTheme.danger)
                .fixedSize(horizontal: false, vertical: true)
            if saveError {
                Text("Settings are unavailable. Close this panel and retry saving in Settings.")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.danger)
            }
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(KeepButtonStyle(emphasis: .quiet))
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save", action: save).buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .keyboardShortcut(.defaultAction).disabled(!isValid)
            }
        }
        .font(.system(size: 13)).padding(20).frame(width: 340)
        .workspacePresentation()
    }

    private func save() {
        guard isValid else { return }
        if onSave(enabled ? value : nil) { dismiss() } else { saveError = true }
    }
}
