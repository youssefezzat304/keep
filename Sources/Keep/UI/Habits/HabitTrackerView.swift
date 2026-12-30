import SwiftUI

struct HabitTrackerView: View {
    let store: HabitStore
    var today: Date = .now
    let canDeleteHabit: Bool
    let onDeleteHabit: (Habit) -> Void
    @State private var showsCreation = false
    @State private var selectedHabitID: UUID?
    @State private var weekSelection = TaskDaySelection()
    @State private var logSelection: HabitLogSelection?
    @State private var deletion: Habit?
    private var selectedHabit: Habit? { store.habits.first { $0.id == selectedHabitID } ?? store.habits.first }
    private var days: [Date] { HabitDates.weekDays(containing: weekSelection.date(today: today, calendar: store.calendar), calendar: store.calendar) }

    var body: some View {
        GeometryReader { geometry in
            KeepScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        Text("Habits").font(.system(size: 34, weight: .bold))
                        Spacer(minLength: 12)
                        Button { showsCreation = true } label: { Label("Add habit", systemImage: "plus") }
                            .buttonStyle(WorkspaceGlassButton(primary: true)).disabled(!store.canEdit)
                    }
                    if let error = store.persistenceError ?? store.recordingError {
                        HStack {
                            Text(error).font(.system(size: 13))
                            Spacer()
                            Button("Retry") { store.retryPersistence() }.buttonStyle(KeepButtonStyle())
                        }.padding(12).background(KeepTheme.highlight, in: RoundedRectangle(cornerRadius: 12))
                    }
                    VStack(alignment: .leading, spacing: 26) {
                        HabitActivityGrid(store: store, today: today, availableWidth: geometry.size.width - 44) { date in
                            weekSelection.select(date, today: today, calendar: store.calendar)
                        }
                        HabitVisualStyle.divider().frame(height: 1)
                        if geometry.size.width >= 960 {
                            let weekWidth = max(480, (geometry.size.width - 76) / 2)
                            HStack(alignment: .top, spacing: 36) {
                                weekProgress.frame(width: weekWidth)
                                statistics.frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                            .overlay(alignment: .leading) {
                                HabitVisualStyle.divider(vertical: true).frame(width: 1)
                                    .padding(.vertical, 8).offset(x: weekWidth + 18)
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            weekProgress.frame(width: 480).frame(maxWidth: .infinity, alignment: .center)
                            HabitVisualStyle.divider().frame(height: 1)
                            statistics
                        }
                    }
                    .padding(20)
                    .background { WorkspaceGlass() }
                }.padding(.bottom, 4).frame(width: geometry.size.width, alignment: .topLeading)
            }
        }
        .padding(20)
        .foregroundStyle(KeepTheme.Focus.ink).tint(KeepTheme.Focus.pine)
        .sheet(isPresented: $showsCreation) { HabitCreationDialog(store: store, today: today) }
        .sheet(item: $logSelection) { selection in HabitAmountDialog(selection: selection, store: store, today: today) }
        .sheet(item: $deletion) { habit in
            HabitDeletionDialog(habit: habit, canDelete: canDeleteHabit && store.canEdit && store.habits.contains(where: { $0.id == habit.id })) {
                onDeleteHabit(habit)
            }
        }
    }
    private var weekProgress: some View {
        HabitWeekProgress(store: store, days: days, today: today, selectedID: selectedHabit?.id, onSelect: { selectedHabitID = $0.id },
            onLogAmount: { logSelection = $0 }, previousWeek: { weekSelection.move(by: -7, today: today, calendar: store.calendar) },
            nextWeek: { weekSelection.move(by: 7, today: today, calendar: store.calendar) }, goToToday: { weekSelection.goToToday() })
            .keepSlide(days.first ?? today)
    }
    private var statistics: some View {
        HabitStatisticsView(store: store, habit: selectedHabit, today: today, onLogAmount: { logSelection = $0 },
                            canDelete: canDeleteHabit, onDelete: { deletion = $0 })
            .id(selectedHabit?.id)
            .transition(.opacity)
            .keepMotion(KeepMotion.page, value: selectedHabit?.id)
    }
}

#Preview("Habit tracker") {
    AppShellView(initialTab: .habits).frame(width: 1000, height: 900)
}
