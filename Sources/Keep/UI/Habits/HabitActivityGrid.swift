import SwiftUI

/// Shows January through December, in Monday-first week columns.
struct HabitActivityGrid: View {
    let store: HabitStore
    let today: Date
    let onSelectDay: (Date) -> Void
    let availableWidth: CGFloat

    init(store: HabitStore, today: Date, availableWidth: CGFloat = 740, onSelectDay: @escaping (Date) -> Void) {
        self.store = store
        self.today = today
        self.onSelectDay = onSelectDay
        self.availableWidth = availableWidth
    }
    private var calendar: Calendar { store.calendar }
    private var year: Int { calendar.component(.year, from: today) }
    private var color: Color { FocusProject.Accent.habits.color }

    var body: some View {
        let snapshot = store.activity(today: today)
        let columns = snapshot.weeks
        let size = ActivityGridStyle.tileSize(availableWidth: availableWidth, columns: columns.count)
        let ink = color
        VStack(alignment: .leading, spacing: ActivityGridStyle.spacing) {
            HStack {
                Text("Habit activity").font(.system(size: 20, weight: .semibold))
                Text(String(year)).font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
                Spacer(minLength: 12)
            }
            HStack(alignment: .top, spacing: ActivityGridStyle.tileSpacing) {
                ForEach(columns.indices, id: \.self) { index in
                    VStack(spacing: ActivityGridStyle.monthSpacing) {
                        VStack(spacing: ActivityGridStyle.tileSpacing) {
                            ForEach(0..<7) { row in dailyTile(columns[index].days[row], size: size, ink: ink) }
                        }
                        Text(columns[index].month)
                            .font(.system(size: 10)).foregroundStyle(KeepTheme.Focus.secondary)
                            .fixedSize().frame(width: size, alignment: .leading)
                    }.keepReveal(index: index, stagger: 0.006)
                }
            }.frame(maxWidth: .infinity, alignment: .center)
            HStack {
                Text("\(snapshot.total) daily goals met in \(String(year))")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
                Spacer()
                HStack(spacing: 4) {
                    Text("Less").font(.system(size: 10))
                    ForEach(0..<5) { level in RoundedRectangle(cornerRadius: 2).fill(fill(level, ink: ink)).frame(width: 9, height: 9) }
                    Text("More").font(.system(size: 10))
                }.foregroundStyle(KeepTheme.Focus.secondary)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Intensity: zero, one, two, three, or four or more habits completed per day")
            }
        }
    }
    private func fill(_ count: Int, ink: Color) -> Color {
        guard count > 0 else { return ActivityGridStyle.fill(level: 0, ink: ink) }
        let intensity = Double(min(count, 4) - 1) / 3
        return ink.mix(with: KeepTheme.Focus.pine, by: intensity)
            .opacity(0.52 + 0.48 * intensity)
    }
    private func dailyTile(_ day: HabitActivitySnapshot.Day, size: CGFloat, ink: Color) -> some View {
        Button { onSelectDay(day.date) } label: {
            RoundedRectangle(cornerRadius: 2).fill(fill(day.count, ink: ink)).frame(width: size, height: size)
        }
        .buttonStyle(ActivitySquareButtonStyle()).disabled(!day.inYear || day.future)
        .opacity(day.inYear ? 1 : 0)
        .help(day.label).accessibilityLabel(day.label).accessibilityHidden(!day.inYear)
    }
}
