import SwiftUI

struct CalendarProjectBlockView: View {
    let block: CalendarProjectBlock
    let hourHeight: CGFloat
    let top: CGFloat
    let visibleHeight: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 9)
        // Keep a readable title even when the first session lasts only seconds.
        let gaps = block.gaps.compactMap { gap -> CalendarGap? in
            let start = max(24, gap.lowerBound / 60 * hourHeight - top)
            let end = min(visibleHeight, gap.upperBound / 60 * hourHeight - top)
            guard end - start >= 1 else { return nil }
            return CalendarGap(start: start, height: end - start, minutes: gap.upperBound - gap.lowerBound)
        }
        let headerHeight = gaps.first?.start ?? visibleHeight

        ZStack(alignment: .topLeading) {
            ButterInk.paper.mix(with: block.project.accentColor, by: 0.33)
            ForEach(gaps) { gap in
                gap.frame(height: gap.height).offset(y: gap.start)
            }
            header(height: headerHeight)
        }
        .foregroundStyle(ButterInk.ink)
        .clipShape(shape)
        .overlay { shape.strokeBorder(ButterInk.ink, lineWidth: 1.25) }
        .contentShape(shape)
    }

    private func header(height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(block.project.name)
                .font(.system(size: 14, weight: .heavy))
            if height >= 38 {
                Text("\(calendarTime(block.startMinute)) – \(calendarTime(block.endMinute))")
                    .font(.system(size: 11, weight: .medium)).monospacedDigit()
            }
            if height >= 56 {
                Text(block.titles.joined(separator: " · ")).font(.system(size: 11, weight: .medium))
            }
            if height >= 76 {
                Text(TimesheetDuration.total(block.seconds)).font(.system(size: 11, weight: .medium)).monospacedDigit()
            }
        }
        .lineLimit(1).minimumScaleFactor(0.8)
        .padding(.leading, 10).padding(.trailing, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, height >= 76 ? 7 : 4)
        .frame(height: height, alignment: .topLeading)
    }
}

private struct CalendarGap: View, Identifiable {
    let start: CGFloat
    let height: CGFloat
    let minutes: Double
    var id: CGFloat { start }

    var body: some View {
        ZStack {
            ButterInk.paper
            Canvas { context, size in
                var lines = Path()
                for x in stride(from: -size.height, to: size.width, by: 10) {
                    lines.move(to: CGPoint(x: x, y: size.height))
                    lines.addLine(to: CGPoint(x: x + size.height, y: 0))
                }
                context.stroke(lines, with: .color(ButterInk.ink.opacity(0.18)), lineWidth: 1)
            }
            if height >= 16 {
                Text("\(Int(minutes.rounded())) min")
                    .font(.system(size: 11, weight: .bold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.horizontal, 4)
                    .background(ButterInk.paper)
            }
        }
        .accessibilityHidden(true)
    }
}

private func calendarTime(_ minute: Double) -> String {
    let value = Int(minute)
    return String(format: "%02d:%02d", value / 60, value % 60)
}

