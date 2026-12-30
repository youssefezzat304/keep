import SwiftUI

struct HabitCreationDialog: View {
    let store: HabitStore
    private let editingHabit: Habit?
    @Environment(\.dismiss) private var dismiss
    @State private var weekdays = Set(HabitWeekday.allCases)
    @Environment(\.self) private var environment
    @State private var name = ""
    @State private var icon = HabitIcon.checkmark
    @State private var goalKind = GoalKind.checkIn
    @State private var target = "20"
    @State private var unit = HabitUnit.minutes
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var hasEndDate = false
    @State private var weeklyEnabled = false
    @State private var weeklyGoal = "3"
    @State private var weeklyMinimum = "1"
    @State private var error: String?
    @FocusState private var nameFocused: Bool
    enum GoalKind: String, CaseIterable { case checkIn, amount
        var title: String { self == .checkIn ? "Daily check-in" : "Daily target" }
    }

    init(store: HabitStore, today: Date = .now, goal: HabitGoal = .checkIn, endDate: Date? = nil, weekdays: Set<HabitWeekday> = Set(HabitWeekday.allCases), habit: Habit? = nil) {
        self.store = store
        editingHabit = habit
        _weeklyEnabled = State(initialValue: habit?.weeklyTargets != nil)
        if let saved = habit?.weeklyTargets {
            let hours = habit?.weeklyUnit == "minutes"
            _weeklyGoal = State(initialValue: hours ? WeeklyTargets.hoursText(saved.goal) : String(saved.goal))
            _weeklyMinimum = State(initialValue: hours ? WeeklyTargets.hoursText(saved.minimum) : String(saved.minimum))
        }
        _name = State(initialValue: habit?.name ?? "")
        _icon = State(initialValue: habit?.icon ?? .checkmark)
        _weekdays = State(initialValue: habit.map { Set($0.weekdays) } ?? weekdays)
        let start = habit.flatMap { TaskDay.date(for: $0.startDay, calendar: store.calendar) } ?? today
        let end = habit.map { $0.endDay.flatMap { TaskDay.date(for: $0, calendar: store.calendar) } } ?? endDate
        if case .amount(let value, let unit) = habit?.goal ?? goal {
            _goalKind = State(initialValue: .amount)
            _target = State(initialValue: String(value))
            _unit = State(initialValue: unit)
        }
        _startDate = State(initialValue: start)
        _endDate = State(initialValue: end ?? store.calendar.date(byAdding: .month, value: 1, to: start) ?? start)
        _hasEndDate = State(initialValue: end != nil)
    }

    @State private var choosingIcon = false
    private var accent: Color { icon.ink(in: environment) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(editingHabit == nil ? "Add habit" : "Edit habit").font(.system(size: 23, weight: .semibold))
            HStack(spacing: 12) {
                iconPicker
                TextField("Habit name", text: $name).modifier(KeepInputStyle(focus: $nameFocused))
                    .accessibilityLabel("Habit name").onSubmit(save)
            }
            Divider()
            HStack(alignment: .top, spacing: 18) {
                schedule.frame(maxWidth: .infinity)
                Divider()
                dailyGoal.frame(maxWidth: .infinity).disabled(editingHabit != nil)
            }.fixedSize(horizontal: false, vertical: true)
            Divider()
            if let error {
                Text(error).font(.system(size: 12)).foregroundStyle(KeepTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                    .buttonStyle(WorkspaceGlassButton())
                Spacer()
                Button(editingHabit == nil ? "Add habit" : "Save changes", action: save)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(WorkspaceGlassButton(primary: true, primaryColor: accent))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || weekdays.isEmpty || !store.canEdit)
            }
        }
        .padding(24).frame(width: 644)
        .keepMotion(KeepMotion.expand, value: weeklyEnabled)
        .keepMotion(KeepMotion.expand, value: hasEndDate)
        .keepMotion(KeepMotion.expand, value: goalKind)
        .keepMotion(KeepMotion.selection, value: icon)
        .keepMotion(KeepMotion.selection, value: weekdays)
        .tint(accent)
        .foregroundStyle(KeepTheme.Focus.ink)
        .presentationBackground {
            // Keep the sheet independent of wallpaper and desktop tinting.
            LinearGradient(colors: [KeepTheme.surface, KeepTheme.Focus.canvas],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .environment(\.calendar, store.calendar)
        .environment(\.timeZone, store.calendar.timeZone)
        .onAppear { nameFocused = true }
        .onChange(of: name) { error = nil }
        .onChange(of: weeklyGoal) { error = nil }
        .onChange(of: weeklyMinimum) { error = nil }
        .onChange(of: weeklyEnabled) { error = nil }
    }

    private var iconPicker: some View {
        Button { choosingIcon = true } label: {
            HStack {
                Image(systemName: icon.rawValue).font(.system(size: 17))
                Image(systemName: "chevron.down").keepChevron(choosingIcon).font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(accent).frame(width: 66, height: 36)
            .background(accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain).accessibilityLabel("Choose habit icon").accessibilityValue(icon.title)
        .popover(isPresented: $choosingIcon) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(40)), count: 4), spacing: 8) {
                ForEach(HabitIcon.allCases) { option in
                    Button { icon = option; choosingIcon = false } label: {
                        Image(systemName: option.rawValue).font(.system(size: 17))
                            .foregroundStyle(option.ink(in: environment)).frame(width: 40, height: 36)
                            .background(icon == option ? accent.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain).accessibilityLabel(option.title)
                    .accessibilityAddTraits(icon == option ? .isSelected : []).help(option.title)
                }
            }.frame(width: 188).padding(12).workspacePresentation()
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Schedule").font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(weekdays.count == 7 ? "Every day" : weekdays.isEmpty ? "Choose a day" : weekdays.count == 1 ? "1 day a week" : "\(weekdays.count) days a week")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            }
            HStack(spacing: 6) {
                ForEach(HabitWeekday.allCases) { day in
                    let selected = weekdays.contains(day)
                    Button {
                        if selected { weekdays.remove(day) } else { weekdays.insert(day) }
                        error = nil
                    } label: {
                        choice(String(day.title(calendar: store.calendar).prefix(2)), selected: selected)
                    }
                    .buttonStyle(HabitChoiceStyle()).accessibilityLabel(day.title(calendar: store.calendar))
                    .accessibilityValue(selected ? "Scheduled" : "Rest day")
                    .accessibilityAddTraits(selected ? .isSelected : []).help(day.title(calendar: store.calendar))
                }
            }
            if editingHabit != nil {
                note("Your progress is saved. Completion rates and streaks follow the new schedule.")
            }
            Divider()
            Toggle(isOn: $weeklyEnabled) {
                Text("Weekly targets").font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(HabitSwitchStyle(accent: accent))
            if weeklyEnabled {
                weeklyField("Weekly goal", value: $weeklyGoal, maximum: weeklyLimit)
                weeklyField(usesHours ? "Minimum hours" : goalKind == .checkIn ? "Minimum check-ins" : "Minimum count",
                            value: $weeklyMinimum, maximum: min(weeklyLimit, parsed(weeklyGoal) ?? weeklyLimit))
                if goalKind == .amount {
                    note(usesHours ? "Hours per week, up to 168. Decimals allowed." : "Up to 70,000 times per week.")
                }
            }
        }
    }

    private var dailyGoal: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Daily goal").font(.system(size: 15, weight: .semibold))
                if editingHabit != nil { Image(systemName: "lock.fill").foregroundStyle(KeepTheme.Focus.secondary) }
            }
            segments("Daily goal", selection: $goalKind, options: GoalKind.allCases) { $0.title }
            if goalKind == .amount {
                HStack(spacing: 8) {
                    Text("Per day")
                    TextField("Amount", text: $target).modifier(KeepInputStyle()).frame(width: 64)
                        .accessibilityLabel("Daily target amount")
                    segments("Target unit", selection: $unit, options: HabitUnit.allCases) { $0.title }
                }
            }
            HStack {
                Text("Starts").frame(width: 76, alignment: .leading)
                HabitDateField(label: "Start date", date: $startDate, calendar: store.calendar)
            }
            Toggle(isOn: $hasEndDate) {
                Text("Set an end date").frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(HabitSwitchStyle(accent: accent))
            if hasEndDate {
                HStack {
                    Text("Ends").frame(width: 76, alignment: .leading)
                    HabitDateField(label: "End date", date: $endDate, calendar: store.calendar)
                }
            }
            if editingHabit != nil { note("Daily goal and dates are fixed after creation.") }
        }.font(.system(size: 13, weight: .medium))
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func choice(_ title: String, selected: Bool) -> some View {
        Text(title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
            .foregroundStyle(selected ? KeepTheme.Focus.onPine : KeepTheme.Focus.ink)
            .frame(maxWidth: .infinity).frame(height: 32)
            .background(selected ? accent : KeepTheme.Focus.ink.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
    }

    private func segments<T: Hashable>(_ label: String, selection: Binding<T>, options: [T], title: @escaping (T) -> String) -> some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.self) { option in
                Button { selection.wrappedValue = option; error = nil } label: {
                    choice(title(option), selected: selection.wrappedValue == option)
                }.buttonStyle(HabitChoiceStyle()).accessibilityLabel("\(label), \(title(option))")
                    .accessibilityAddTraits(selection.wrappedValue == option ? .isSelected : [])
            }
        }.padding(3).background(KeepTheme.Focus.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }

    private var weeklyLimit: Int { usesHours ? WeeklyTargets.maximumMinutes : goalKind == .checkIn ? 7 : 70000 }
    private func parsed(_ value: String) -> Int? { usesHours ? WeeklyTargets.parseHours(value) : Int(value) }

    private func weeklyField(_ label: String, value: Binding<String>, maximum: Int) -> some View {
        let current = parsed(value.wrappedValue) ?? 0
        let step = usesHours ? 15 : 1
        let units = usesHours ? "hours" : goalKind == .checkIn ? "check-ins" : "times"
        func adjust(_ amount: Int) {
            let number = max(1, min(maximum, amount))
            value.wrappedValue = usesHours ? WeeklyTargets.hoursText(number) : String(number)
        }
        return HStack {
            Text(label).font(.system(size: 13))
            Spacer()
            HStack(spacing: 0) {
                Button { adjust(min(current, weeklyLimit) - step) } label: {
                    Image(systemName: "minus").frame(width: 32, height: 32).contentShape(Rectangle())
                }.disabled(current <= 1).accessibilityLabel("Decrease \(label)")
                Divider().frame(height: 18)
                TextField(label, text: value).textFieldStyle(.plain).multilineTextAlignment(.center)
                    .frame(width: 68).monospacedDigit().accessibilityLabel("\(label), \(units) per week")
                Divider().frame(height: 18)
                Button { adjust(max(0, current) + step) } label: {
                    Image(systemName: "plus").frame(width: 32, height: 32).contentShape(Rectangle())
                }.disabled(current >= maximum).accessibilityLabel("Increase \(label)")
            }
            .buttonStyle(.plain)
            .background { GlassControlSurface(raised: true) }
        }
    }

    private var usesHours: Bool { goalKind == .amount && unit == .minutes }
    private func targets() throws -> WeeklyTargets? {
        guard weeklyEnabled else { return nil }
        return try WeeklyTargets.parse(goal: weeklyGoal, minimum: weeklyMinimum, hours: usesHours,
            maximum: weeklyLimit)
    }
    private func save() {
        if let editingHabit {
            do {
                try store.update(habitID: editingHabit.id, name: name, icon: icon, weekdays: HabitWeekday.allCases.filter { weekdays.contains($0) }, weeklyTargets: targets())
                dismiss()
            } catch { self.error = error.localizedDescription }
            return
        }
        let goal: HabitGoal
        if goalKind == .amount {
            guard let value = Int(target) else { error = HabitError.invalidGoal.localizedDescription; return }
            goal = .amount(target: value, unit: unit)
        } else { goal = .checkIn }
        do {
            try store.add(name: name, icon: icon, startDay: TaskDay.id(for: startDate, calendar: store.calendar), endDay: hasEndDate ? TaskDay.id(for: endDate, calendar: store.calendar) : nil, goal: goal, weekdays: HabitWeekday.allCases.filter { weekdays.contains($0) }, weeklyTargets: targets())
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

private struct HabitChoiceStyle: ButtonStyle {
    @Environment(\.isFocused) private var focused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .keepPress(configuration.isPressed)
            .overlay {
                RoundedRectangle(cornerRadius: 9)
                    .strokeBorder(focused ? KeepTheme.focusRing : .clear, lineWidth: 2)
                    .padding(-2).allowsHitTesting(false)
            }
    }
}

private struct HabitSwitchStyle: ToggleStyle {
    let accent: Color

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Capsule()
                    .fill(configuration.isOn ? accent : KeepTheme.Focus.ink.opacity(0.18))
                    .frame(width: 42, height: 24)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).frame(width: 20, height: 20).padding(2)
                    }
            }.contentShape(Rectangle())
        }
        .buttonStyle(HabitChoiceStyle())
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

struct HabitLogSelection: Identifiable {
    let habit: Habit
    let dayID: String
    var id: String { "\(habit.id)/\(dayID)" }
}

struct HabitAmountDialog: View {
    let selection: HabitLogSelection
    let store: HabitStore
    let today: Date
    @Environment(\.dismiss) private var dismiss
    @State private var amount: String
    @State private var error: String?
    init(selection: HabitLogSelection, store: HabitStore, today: Date) {
        self.selection = selection; self.store = store; self.today = today
        _amount = State(initialValue: String(store.manualAmount(habitID: selection.habit.id, on: selection.dayID)))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(selection.habit.name, systemImage: selection.habit.icon.rawValue).font(.system(size: 19, weight: .semibold))
            Text(selection.dayID + " · " + selection.habit.goal.summary).font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
            TextField(selection.habit.goal.minuteTarget != nil ? "Manual minutes" : "Amount", text: $amount).modifier(KeepInputStyle()).accessibilityLabel(selection.habit.goal.minuteTarget != nil ? "Manually logged minutes" : "Completed amount")
                .onSubmit(save)
                .onChange(of: amount) { error = nil }
            if selection.habit.goal.minuteTarget != nil {
                Text(store.recordedDataAvailable ? "Recorded: \(TaskTimeTotals.minutesLabel(seconds: store.timedSeconds(habitID: selection.habit.id, on: selection.dayID))) · Total: \(store.amount(for: selection.habit, on: selection.dayID)) min" : "Recorded time is unavailable. Retry loading your workspace to review the total.")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            }
            Text(selection.habit.goal.minuteTarget != nil ? "Use 0 to clear manual minutes. Recorded timer progress stays intact." : "Use 0 to clear this day’s progress.").font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
            Button("Meet daily target") { amount = String(max(0, selection.habit.goal.target - Int(store.timedSeconds(habitID: selection.habit.id, on: selection.dayID) / 60))) }.buttonStyle(KeepButtonStyle(emphasis: .quiet)).disabled(selection.habit.goal.minuteTarget != nil && !store.recordedDataAvailable)
            if let error { Text(error).font(.system(size: 12)).foregroundStyle(KeepTheme.danger) }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction).buttonStyle(KeepButtonStyle(emphasis: .quiet))
                Spacer()
                Button("Save", action: save).keyboardShortcut(.defaultAction).buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .disabled(selection.habit.goal.minuteTarget != nil && !store.recordedDataAvailable)
            }
        }.padding(24).frame(width: 380).workspacePresentation()
    }
    private func save() {
        guard let value = Int(amount), store.setAmount(value, habitID: selection.habit.id, on: selection.dayID, today: today) else {
            error = "Enter an amount from 0 to 1,000,000 for an active day."
            return
        }
        dismiss()
    }

}
