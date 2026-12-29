import SwiftUI

struct CalendarProjectBlockView: View {
    let block: CalendarProjectBlock
    let hourHeight: CGFloat
    let visibleHeight: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            let colors = block.project.accent.calendarColors
            colors.fill.overlay {
                LinearGradient(colors: [.white.opacity(0.13), .clear, colors.edge.opacity(0.22)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            ForEach(Array(block.gaps.enumerated()), id: \.offset) { _, gap in
                let height = CGFloat(gap.upperBound - gap.lowerBound) / 60 * hourHeight
                CalendarGapFill()
                    .overlay {
                        if height >= 24, CGFloat(gap.lowerBound - block.startMinute) / 60 * hourHeight + height / 2 >= 80 {
                            Text("Gap").font(.system(size: 9)).foregroundStyle(KeepTheme.Focus.secondary)
                        }
                    }
                    .frame(height: height)
                    .offset(y: CGFloat(gap.lowerBound - block.startMinute) / 60 * hourHeight)
                    .accessibilityHidden(true)
            }
            Rectangle().fill(colors.edge).frame(width: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.project.name)
                    .font(.system(size: 13, weight: .semibold))
                if visibleHeight >= 38 {
                    Text("\(calendarTime(block.startMinute)) – \(calendarTime(block.endMinute))")
                        .font(.system(size: 11)).monospacedDigit()
                }
                if visibleHeight >= 56 {
                    Text(block.titles.joined(separator: " · ")).font(.system(size: 11))
                }
                if visibleHeight >= 76 {
                    Text(TimesheetDuration.clock(block.seconds)).font(.system(size: 11)).monospacedDigit()
                }
            }
            .lineLimit(1).minimumScaleFactor(0.8)
            .padding(.leading, 10).padding(.trailing, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, visibleHeight >= 76 ? 7 : 4)
            .frame(height: visibleHeight, alignment: .topLeading)
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .overlay {
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(.white.opacity(0.36), lineWidth: 0.75)
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
        .shadow(color: .black.opacity(0.07), radius: 1.5, y: 1)
    }
}

private struct CalendarGapFill: View {
    var body: some View {
        KeepTheme.Focus.canvas.opacity(0.68)
            .overlay {
                Canvas { context, size in
                    var path = Path()
                    for x in stride(from: -size.height, through: size.width, by: 9) {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x + size.height, y: size.height))
                    }
                    context.stroke(path, with: .color(KeepTheme.Focus.secondary.opacity(0.18)), lineWidth: 1)
                }
            }
            .clipped().allowsHitTesting(false)
    }
}

struct CalendarBlockEntries: View {
    let block: CalendarProjectBlock
    let workspace: WorkspaceModel
    let onSelect: (RecordedSession) -> Void
    @Environment(\.dismiss) private var dismiss
    private var sessions: [RecordedSession] {
        _ = workspace.readIndex.revision
        return block.sessions.compactMap { workspace.readIndex.sessions[$0.id] }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(block.project.name).font(KeepTheme.headingFont(size: 26)).fixedSize(horizontal: false, vertical: true)
            Text("\(sessions.count) recorded entries · \(TimesheetDuration.total(sessions.reduce(0) { $0 + $1.seconds }))")
                .font(.system(size: 13)).foregroundStyle(KeepTheme.mutedInk)
            KeepScrollView {
                VStack(spacing: 8) {
                    ForEach(sessions) { session in
                        Button { onSelect(session) } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(session.title).font(.system(size: 14, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                                    Text("\(session.startTime) – \(session.editableEndTime) · \(session.source.title)")
                                        .font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "pencil").accessibilityHidden(true)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6)
                        }
                        .buttonStyle(KeepButtonStyle(emphasis: .quiet))
                        .accessibilityLabel("Edit \(session.title), \(session.startTime) to \(session.editableEndTime)")
                    }
                }
            }.frame(height: min(340, max(84, CGFloat(sessions.count) * 84)))
            Text("Shaded gaps contain no recorded time.").font(.system(size: 12)).foregroundStyle(KeepTheme.mutedInk)
            HStack {
                Spacer()
                Button("Close") { dismiss() }.buttonStyle(KeepButtonStyle(emphasis: .quiet)).keyboardShortcut(.cancelAction)
            }
        }.padding(24).frame(width: 430).foregroundStyle(KeepTheme.ink).background(KeepTheme.paper)
    }
}

private func calendarTime(_ minute: Double) -> String {
    let value = Int(minute)
    return String(format: "%02d:%02d", value / 60, value % 60)
}

