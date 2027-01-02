import SwiftUI

struct DashboardDayHeader: View {
    @Environment(\.dashboardScale) private var scale
    let day: TimesheetDay
    let isToday: Bool
    var total: TimeInterval?

    var body: some View {
        let diameter: CGFloat = total == nil ? 28 * scale : 28
        return VStack(spacing: 2) {
            Text(day.label.capitalized).font(.system(size: total == nil ? 15 * scale : 15, weight: .heavy))
            Text(day.number.hasPrefix("0") ? String(day.number.dropFirst()) : day.number)
                .font(.system(size: total == nil ? 19 * scale : 19, weight: .heavy))
                .foregroundStyle(isToday ? ButterInk.paper : ButterInk.ink)
                .frame(width: diameter, height: diameter)
                .background(isToday ? ButterInk.ink : .clear, in: Circle())
            if let total {
                Text(TimesheetDuration.total(total))
                    .font(.system(size: 13, weight: .medium)).monospacedDigit().foregroundStyle(ButterInk.ink)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isToday ? "Today" : "")
    }
}
