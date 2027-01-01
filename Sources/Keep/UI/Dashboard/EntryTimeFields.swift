import SwiftUI

struct EntryTimeFields: View {
    let context: RecordedSession
    let accent: Color
    @Binding var start: String
    @Binding var end: String
    @Binding var invalidDuration: Bool
    @Binding var error: (any Error)?
    let submit: () -> Void
    @State private var typedDuration: String?
    @FocusState private var focused: Field?
    private enum Field { case start, end, duration }

    private var duration: String {
        guard let from = context.date(for: start, isEnd: false),
              let to = context.date(for: end, isEnd: true), to > from else { return "" }
        let seconds = Int(to.timeIntervalSince(from).rounded())
        if seconds % 60 != 0 { return TimesheetDuration.clock(Double(seconds)) }
        return String(format: "%dh %02dm", seconds / 3600, seconds / 60 % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: 10) {
                field("Start", .start, $start)
                Image(systemName: "arrow.right").frame(height: 36).accessibilityHidden(true)
                field("End", .end, $end)
                field("Duration", .duration, Binding(get: { typedDuration ?? duration }, set: changeDuration))
            }
            if invalidDuration {
                Text("Enter a duration such as 1h 30m that ends by midnight.")
                    .font(.caption).foregroundStyle(KeepTheme.danger)
            } else if let error {
                Text(error.localizedDescription)
                    .font(.caption).foregroundStyle(KeepTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: focused) { _, field in
            if field != .duration && !invalidDuration { typedDuration = nil }
        }
        .onChange(of: context.dayID) { clearDuration() }
    }

    private func field(_ title: String, _ field: Field, _ text: Binding<String>) -> some View {
        let highlighted = field == .duration
        let futureEnd = field == .end && (error as? CalendarEntryError) == .futureTime
        return VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.system(size: 13, weight: .semibold))
            TextField(highlighted ? "1h 00m" : "HH:mm", text: Binding(get: { text.wrappedValue }, set: {
                error = nil
                if !highlighted { clearDuration() }
                text.wrappedValue = $0
            }))
            .focused($focused, equals: field)
            .textFieldStyle(.plain).monospacedDigit()
            .font(.system(size: 15, weight: highlighted ? .semibold : .regular))
            .foregroundStyle(highlighted ? accent : KeepTheme.Focus.ink)
            .padding(.horizontal, 12).frame(height: 36)
            .background(accent.opacity(highlighted ? 0.14 : 0), in: RoundedRectangle(cornerRadius: 9))
            .background { GlassControlSurface() }
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(futureEnd ? KeepTheme.danger : (focused == field ? accent : .clear), lineWidth: 2).allowsHitTesting(false) }
            .accessibilityLabel(title)
            .accessibilityHint(futureEnd ? error?.localizedDescription ?? "" : "")
            .help(highlighted ? "Enter minutes, 1h 30m or HH:mm:ss to adjust End" : "HH:mm or HH:mm:ss · \(context.timeZoneID) · 24:00 ends at midnight")
            .onSubmit(submit)
        }
    }

    private func clearDuration() {
        typedDuration = nil
        invalidDuration = false
    }

    private func changeDuration(_ input: String) {
        typedDuration = input
        guard let value = context.endTime(startTime: start, duration: input) else {
            invalidDuration = true
            return
        }
        invalidDuration = false
        end = value
    }
}
