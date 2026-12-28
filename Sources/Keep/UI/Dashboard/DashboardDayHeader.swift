import SwiftUI

struct DashboardDayHeader: View {
    let day: TimesheetDay
    let isToday: Bool
    var total: TimeInterval?

    var body: some View {
        VStack(spacing: 2) {
            Text(day.label.capitalized).font(.system(size: 14))
            Text(day.number.hasPrefix("0") ? String(day.number.dropFirst()) : day.number)
                .font(.system(size: 17, weight: isToday ? .semibold : .regular))
                .foregroundStyle(isToday ? KeepTheme.Focus.onPine : KeepTheme.Focus.ink)
                .frame(width: 26, height: 26)
                .background(isToday ? KeepTheme.Focus.pine : .clear, in: Circle())
            if let total {
                Text(TimesheetDuration.total(total))
                    .font(.system(size: 11)).monospacedDigit().foregroundStyle(KeepTheme.Focus.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isToday ? "Today" : "")
    }
}
