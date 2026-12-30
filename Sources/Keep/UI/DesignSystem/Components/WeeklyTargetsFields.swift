import SwiftUI

struct WeeklyTargetsFields: View {
    @Binding var enabled: Bool
    @Binding var goal: String
    @Binding var minimum: String
    let unit: String
    let maximum: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Weekly targets", isOn: $enabled).toggleStyle(KeepCheckboxStyle())
            if enabled {
                target("Goal", text: $goal)
                target("At least", text: $minimum)
                Text("Set a goal and a minimum of up to \(maximum) \(unit) per week.")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .keepMotion(KeepMotion.expand, value: enabled)
    }

    private func target(_ label: String, text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            Text(label).font(.system(size: 13, weight: .medium)).frame(width: 90, alignment: .leading)
            TextField(label, text: text).modifier(KeepInputStyle()).frame(width: 90)
                .accessibilityLabel("\(label), \(unit) per week")
            Text("\(unit) / week").font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
        }
    }
}

struct GoalRing: View {
    let fraction: Double
    let color: Color
    var minimum: Double?

    var body: some View {
        ZStack {
            Circle().stroke(KeepTheme.Focus.ink.opacity(0.09), lineWidth: 6)
            KeepProgress { progress in
                Circle().trim(from: 0, to: min(1, max(0, fraction)) * progress)
                    .stroke(color.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .keepMotion(KeepMotion.expand, value: fraction)
            if let minimum, minimum < 1 {
                Circle().fill(KeepTheme.Focus.ink).frame(width: 5, height: 5)
                    .overlay(Circle().stroke(KeepTheme.Focus.canvas, lineWidth: 1))
                    .offset(y: -31).rotationEffect(.degrees(minimum * 360))
            }
            Text(fraction.formatted(.percent.precision(.fractionLength(0))))
                .keepNumber(fraction.formatted(.percent.precision(.fractionLength(0))))
                .font(.system(size: 15, weight: .semibold)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6).frame(width: 48)
        }
        .frame(width: 62, height: 62).padding(4)
    }
}

struct WeeklyTargetsProgress: View {
    let targets: WeeklyTargets
    let amount: Double
    let color: Color
    let format: (Double) -> String

    var body: some View {
        HStack(spacing: 16) {
            GoalRing(fraction: amount / Double(targets.goal), color: color,
                     minimum: Double(targets.minimum) / Double(targets.goal))
            VStack(alignment: .leading, spacing: 5) {
                Text("\(format(amount)) this week").font(.system(size: 15, weight: .semibold))
                Text("Goal \(format(Double(targets.goal)))")
                Text("At least \(format(Double(targets.minimum)))").foregroundStyle(KeepTheme.Focus.secondary)
                if amount >= Double(targets.minimum) {
                    Text(amount >= Double(targets.goal) ? "Goal reached" : "Weekly minimum reached")
                        .foregroundStyle(KeepTheme.Focus.pine)
                }
            }.font(.system(size: 12)).monospacedDigit()
        }.accessibilityElement(children: .combine)
    }
}
