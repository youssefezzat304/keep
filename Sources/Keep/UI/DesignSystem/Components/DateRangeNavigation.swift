import SwiftUI

struct DateRangeNavigation: View {
    @Environment(\.dashboardScale) private var scale
    let start: Date
    let endDay: Date
    let calendar: Calendar
    let unit: String
    let pickerLabel: String
    let canMoveForward: Bool
    let move: (Int) -> Void
    let chooseDates: () -> Void
    let returnToThisWeek: (() -> Void)?

    var usesInk = false

    private var title: String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = calendar.locale
        formatter.dateFormat = "d MMM yyyy"
        return "\(formatter.string(from: start)) – \(formatter.string(from: endDay))"
    }

    var body: some View {
        let range = title
        HStack(spacing: 6) {
            Button { move(-1) } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous \(unit)")
            Button(action: chooseDates) { Text(range).font(.system(size: usesInk ? 16 * scale : 12, weight: usesInk ? .heavy : .regular)).lineLimit(1).padding(.horizontal, usesInk ? 12 : 0) }
                .accessibilityLabel("\(pickerLabel), \(range)")
            Button { move(1) } label: { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next \(unit)")
                .disabled(!canMoveForward)
            if let returnToThisWeek {
                Button(action: returnToThisWeek) { Image(systemName: "arrow.uturn.backward") }
                    .accessibilityLabel("Return to this week").help("This week")
            }
        }
        .modifier(RangeStyle(usesInk: usesInk))
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct RangeStyle: ViewModifier {
    let usesInk: Bool

    func body(content: Content) -> some View {
        if usesInk { content.buttonStyle(InkButtonStyle()) }
        else { content.buttonStyle(WorkspaceGlassButton()) }
    }
}
