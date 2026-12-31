import SwiftUI

struct CalendarProjectBlockView: View {
    let block: CalendarProjectBlock
    let hourHeight: CGFloat
    let top: CGFloat
    let visibleHeight: CGFloat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let colors = block.project.accent.calendarColors
        let solid = opaque || contrast == .increased
        let tint = scheme == .dark ? 0.19 : 0.15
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
            KeepTheme.Focus.canvas.opacity(solid ? 1 : 0.22)
                .overlay {
                    LinearGradient(colors: [colors.edge.opacity(tint), colors.edge.opacity(tint * 0.48)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .background(colors.fill.opacity(solid ? 0.65 : 0.10))
                        .overlay(alignment: .top) {
                            Canvas { context, size in
                                for gap in gaps {
                                    let rect = CGRect(x: 0, y: gap.start, width: size.width, height: gap.height)
                                    context.fill(Path(rect), with: .color(.black))
                                }
                            }
                            .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                }
            ForEach(gaps) { gap in
                gap.frame(height: gap.height).offset(y: gap.start)
            }
            Rectangle().fill(colors.edge).frame(width: 3)
            header(height: headerHeight)
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .clipShape(shape)
        .overlay { shape.strokeBorder(colors.edge.opacity(solid ? 0.85 : 0.48), lineWidth: 0.8) }
        .contentShape(shape)
    }

    private func header(height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(block.project.name)
                .font(.system(size: 13, weight: .semibold))
            if height >= 38 {
                Text("\(calendarTime(block.startMinute)) – \(calendarTime(block.endMinute))")
                    .font(.system(size: 11)).monospacedDigit()
            }
            if height >= 56 {
                Text(block.titles.joined(separator: " · ")).font(.system(size: 11))
            }
            if height >= 76 {
                Text(TimesheetDuration.total(block.seconds)).font(.system(size: 11)).monospacedDigit()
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
        HStack(spacing: 6) {
            dash
            if height >= 16 {
                Text("\(Int(minutes.rounded())) min")
                    .font(.system(size: 10, weight: .medium)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.8).layoutPriority(1)
                dash
            }
        }
        .padding(.horizontal, 10)
        .foregroundStyle(KeepTheme.Focus.secondary)
        .opacity(height >= 6 ? 1 : 0)
        .accessibilityHidden(true)
    }

    private var dash: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 0.5))
            path.addLine(to: CGPoint(x: size.width, y: 0.5))
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
        }
        .frame(height: 1)
        .opacity(0.55)
    }
}

private func calendarTime(_ minute: Double) -> String {
    let value = Int(minute)
    return String(format: "%02d:%02d", value / 60, value % 60)
}

