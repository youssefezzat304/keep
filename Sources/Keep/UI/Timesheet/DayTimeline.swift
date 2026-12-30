import SwiftUI

struct DayTimeline: View {
    let accent: Color
    let items: [TimesheetDayProjection.TimelineItem]
    let entryCount: Int
    let edit: (RecordedSession) -> Void
    let openProject: (FocusProject) -> Void
    @Environment(\.self) private var environment

    private let entryHeight: CGFloat = 60
    private let intervalHeight: CGFloat = 30
    private let gutter: CGFloat = 52
    private let scrollbarInset: CGFloat = 16

    var body: some View {
        let height = CGFloat(entryCount) * entryHeight + CGFloat(items.count - entryCount) * intervalHeight
        KeepSlimScrollView(trailingInset: scrollbarInset) {
            LazyVStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    row(items[index], first: index == 0, last: index == items.count - 1)
                }
            }
            .frame(height: height, alignment: .top)
        }
        // Place the scrollbar in the sheet margin without moving the duration column.
        .padding(.trailing, -scrollbarInset)
        .frame(height: min(height, 330))
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder private func row(_ item: TimesheetDayProjection.TimelineItem, first: Bool, last: Bool) -> some View {
        switch item {
        case .entry(let number, let session):
            Button { edit(session) } label: {
                HStack(spacing: 6) {
                    marker(first: first, last: last) {
                        Text(number.formatted()).font(.system(size: 12, weight: .semibold))
                            .minimumScaleFactor(0.6).lineLimit(1)
                            .foregroundStyle(KeepTheme.Focus.onPine)
                            .frame(width: 26, height: 26)
                            .background(accent, in: Circle())
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        Text("\(session.startTime) – \(session.editableEndTime) · \(session.source.title)")
                            .font(.system(size: 12)).monospacedDigit().foregroundStyle(KeepTheme.Focus.secondary)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Text(TimesheetDuration.clock(session.seconds))
                        .font(.system(size: 14, weight: .semibold)).monospacedDigit().fixedSize()
                }
                .padding(.trailing, 10).frame(height: entryHeight)
            }
            .buttonStyle(TimelineButtonStyle())
            .help("Edit \(session.title)")
            .accessibilityLabel("Edit entry \(number), \(session.title), \(session.source.title), \(session.startTime) to \(session.editableEndTime)")
            .accessibilityValue(TimesheetDuration.clock(session.seconds))

        case .idle(let seconds):
            marker {
                Text(duration(seconds)).font(.system(size: 11, weight: .medium)).monospacedDigit()
                    .foregroundStyle(KeepTheme.Focus.secondary)
                    .padding(.vertical, 3)
            }
            .frame(maxWidth: .infinity, alignment: .leading).frame(height: intervalHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Unrecorded time, \(TimesheetDuration.clock(seconds))")
            .help("Unrecorded time · \(TimesheetDuration.clock(seconds))")

        case .project(let project, let seconds):
            Button { openProject(project) } label: {
                HStack(spacing: 6) {
                    marker { Circle().frame(width: 10, height: 10).padding(.vertical, 2) }
                    Image(systemName: "folder")
                    Text(project.name).lineLimit(1)
                    Text("· \(duration(seconds))").fixedSize()
                    Spacer(minLength: 0)
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(project.labelColor(in: environment))
                .frame(height: intervalHeight)
            }
            .buttonStyle(TimelineButtonStyle())
            .accessibilityLabel("Show \(project.name) entries for this day")
            .accessibilityValue(TimesheetDuration.clock(seconds))
            .help("Open \(project.name) · \(TimesheetDuration.clock(seconds))")
        }
    }

    private func marker(first: Bool = false, last: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0) {
            line.opacity(first ? 0 : 1)
            content().fixedSize(horizontal: false, vertical: true)
            line.opacity(last ? 0 : 1)
        }
        .frame(width: gutter)
    }

    private var line: some View {
        Rectangle().fill(KeepTheme.Focus.secondary.opacity(0.35)).frame(width: 1.5)
            .accessibilityHidden(true)
    }

    private func duration(_ seconds: TimeInterval) -> String {
        if seconds < 1 { return "<1 s" }
        if seconds < 60 { return "\(Int(seconds)) s" }
        if seconds < 3600 { return "\(Int(seconds / 60)) m" }
        return TimesheetDuration.total(seconds)
    }
}

private struct TimelineButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isFocused) private var focused
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        configuration.label
            .contentShape(Rectangle())
            .background(hovered ? Color.white.opacity(scheme == .dark ? 0.14 : 0.9) : .clear, in: shape)
            .overlay { shape.strokeBorder(focused ? KeepTheme.focusRing : .clear, lineWidth: 2).allowsHitTesting(false) }
            .opacity(configuration.isPressed ? 0.7 : 1)
            .onHover { hovered = $0 }
    }
}
