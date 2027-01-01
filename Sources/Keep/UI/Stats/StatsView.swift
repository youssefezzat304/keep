import SwiftUI

struct StatsView: View {
    enum Section: String, CaseIterable {
        case overview = "Overview", goals = "Goals", habits = "Habits"

        var symbol: String {
            switch self {
            case .overview: "chart.bar"
            case .goals: "target"
            case .habits: "checkmark.circle"
            }
        }
    }

    @State private var section: Section
    let workspace: WorkspaceModel
    let tasks: DailyTaskStore
    let habits: HabitStore
    @Bindable var preferences: AppPreferences
    let isVisible: Bool
    @State private var model = StatsModel()
    @State private var showsDates = false
    @State private var showsProjects = false
    @State private var showsTasks = false
    @State private var showsGoal = false
    @Environment(\.self) private var environment
    @State private var goalProject: FocusProject?

    init(workspace: WorkspaceModel, tasks: DailyTaskStore, habits: HabitStore, preferences: AppPreferences, isVisible: Bool, initialQuery: StatsQuery = StatsQuery(), initialSection: Section = .overview) {
        self.workspace = workspace; self.tasks = tasks; self.habits = habits
        self.preferences = preferences; self.isVisible = isVisible
        _section = State(initialValue: initialSection)
        _model = State(initialValue: StatsModel(query: initialQuery))
    }

    private var calendar: Calendar { StatsSnapshot.calendar(workspace.calendar) }
    private var range: StatsRange { model.query.range(now: .now, calendar: calendar) }

    var body: some View {
        // Measure the proposed viewport, never the content that uses this width.
        // Native scrollbar insets otherwise create a self-expanding layout loop.
        GeometryReader { viewport in
            let inset: CGFloat = viewport.size.width < 820 ? 12 : 18
            VStack(alignment: .leading, spacing: 16) {
                header
                KeepScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let error = model.calculationError {
                            issue(error) { refresh() }
                        }
                        if let snapshot = model.snapshot ?? model.outgoingSnapshot {
                            if !workspace.canTrack {
                                issue("Your focus history couldn’t be loaded.") { workspace.retryPersistence(); refresh() }
                            }
                            switch section {
                            case .overview:
                                if workspace.canTrack {
                                    focusContent(snapshot, contentWidth: max(0, viewport.size.width - 2 * inset))
                                }
                                tasksContent(snapshot)
                            case .goals:
                                if workspace.canTrack {
                                    goal(snapshot)
                                    projectCosts(snapshot)
                                }
                            case .habits:
                                habitsContent(snapshot)
                                streaks(snapshot)
                            }
                            if let error = preferences.persistenceError { issue(error) { preferences.retryPersistence() } }
                        } else if model.calculationError == nil {
                            ProgressView("Preparing your statistics…").padding(32).frame(maxWidth: .infinity)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(section)
                .keepSlide((model.snapshot ?? model.outgoingSnapshot)?.range.start ?? range.start)
                .allowsHitTesting(model.outgoingSnapshot == nil)
                .accessibilityHidden(model.outgoingSnapshot != nil)
                .opacity(model.outgoingSnapshot == nil ? 1 : 0.65)
                .keepMotion(KeepMotion.page, value: section)
                .keepMotion(KeepMotion.page, value: model.outgoingSnapshot != nil)
                .padding(inset)
                .background { WorkspaceGlass(radius: 28, tintOpacity: 0.19) }
            }
            .frame(width: viewport.size.width, height: viewport.size.height)
        }
        .padding(20)
        .foregroundStyle(KeepTheme.Focus.ink).tint(KeepTheme.Focus.pine)
        .task(id: isVisible) { if isVisible { refresh() } else { model.cancel() } }
        .onChange(of: model.query) { _, _ in refresh() }
        .onChange(of: workspace.displayInstant) { _, _ in refresh() }
        .onChange(of: tasks.revision) { _, _ in refresh() }
        .onChange(of: habits.revision) { _, _ in refresh() }
        .onChange(of: workspace.readIndex.revision) { _, _ in refresh() }
        .onChange(of: workspace.loadFailed) { _, _ in refresh() }
        .onDisappear { model.cancel() }
        .popover(isPresented: $showsDates) {
            StatsDateRangePicker(range: range, calendar: calendar, now: .now) { start, end in
                model.query.customStart = start; model.query.customEnd = end; model.query.period = .custom; model.query.anchor = nil
            }
        }
        .popover(isPresented: $showsTasks) {
            StatsTaskPicker(options: model.taskOptions, selection: model.query.taskKeys) { model.query.taskKeys = $0 }
        }
        .popover(isPresented: $showsProjects) {
            StatsProjectPicker(options: model.projects, selection: model.query.projectID) { projectID in
                if model.query.projectID != projectID {
                    model.query.projectID = projectID
                    model.query.taskKeys = nil
                }
            }
        }
        .sheet(item: $goalProject) { project in ProjectGoalsDialog(workspace: workspace, project: project) }
        .sheet(isPresented: $showsGoal) { StatsGoalEditor(preferences: preferences) }
    }

    private func refresh() {
        guard isVisible else { return }
        model.refresh(workspace: workspace, tasks: tasks, habits: habits)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack { sectionPicker; Spacer(); filters }.fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 8) { sectionPicker; filters }
            }
            ViewThatFits(in: .horizontal) {
                HStack { periodPicker; Spacer(minLength: 0); dateNavigation }
                VStack(alignment: .leading, spacing: 8) { periodPicker; dateNavigation }
            }
        }
    }

    private var sectionPicker: some View {
        HStack(spacing: 18) {
            Text("Stats").font(.system(size: 32, weight: .bold)).fixedSize()
            WorkspacePagePicker(label: "Stats", pages: Section.allCases, page: section,
                                title: \.rawValue, symbol: \.symbol, select: { section = $0 })
                .fixedSize()
        }
    }

    private var filters: some View {
        HStack(spacing: 8) { projectPicker; taskPicker; clearFilters }
    }

    private var periodPicker: some View {
        HStack(spacing: 2) {
            ForEach(StatsPeriod.allCases, id: \.self) { period in
                Button {
                    if period == .custom { showsDates = true }
                    else { model.query.period = period; model.query.anchor = nil }
                } label: {
                    Text(period.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(model.query.period == period ? KeepTheme.Focus.onPine : KeepTheme.Focus.ink)
                        .padding(.horizontal, 12).frame(height: 28)
                        .background(model.query.period == period ? KeepTheme.Focus.pine : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.query.period == period ? .isSelected : [])
            }
        }.padding(4).background { WorkspaceGlass(radius: 18) }
    }
    private var dateNavigation: some View {
        let dates = range
        return DateRangeNavigation(
            start: dates.start, endDay: dates.endDay(calendar: calendar), calendar: calendar,
            unit: "period", pickerLabel: "Choose custom dates", canMoveForward: canMoveForward,
            move: { model.query.move($0, now: .now, calendar: calendar) },
            chooseDates: { showsDates = true },
            returnToThisWeek: model.query.anchor != nil || model.query.period == .custom ? {
                model.query.anchor = nil
                model.query.period = .week
            } : nil
        )
    }

    private var canMoveForward: Bool {
        var next = model.query
        next.move(1, now: .now, calendar: calendar)
        return next != model.query
    }
    private var projectPicker: some View {
        Button { showsProjects = true } label: {
            Label(model.projects.first { $0.id == model.query.projectID }.map { $0.name + ($0.deleted ? " (Deleted)" : "") } ?? "All projects", systemImage: "folder")
                .lineLimit(1)
        }.buttonStyle(WorkspaceGlassButton()).accessibilityLabel("Filter by project")
    }
    private var taskPicker: some View {
        Button { showsTasks = true } label: {
            Label(model.query.taskKeys.map { "\($0.count) \($0.count == 1 ? "task" : "tasks") selected" } ?? "All tasks", systemImage: "checklist")
        }
        .buttonStyle(WorkspaceGlassButton()).disabled(model.query.projectID == nil)
        .help(model.query.projectID == nil ? "Choose a project to filter its recorded tasks" : "Choose recorded task names")
    }
    @ViewBuilder private var clearFilters: some View {
        if model.query.projectID != nil {
            Button("Clear filters") { model.query.projectID = nil; model.query.taskKeys = nil }
                .buttonStyle(WorkspaceGlassButton())
        }
    }

    private func focusContent(_ snapshot: StatsSnapshot, contentWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: contentWidth >= 820 ? 4 : 2), spacing: 16) {
                metric("Focus time", symbol: "clock", value: TimesheetDuration.total(snapshot.total))
                if let minutes = preferences.weeklyFocusGoalMinutes, minutes > 0 {
                    let progress = snapshot.weeklyGoalSeconds / Double(minutes * 60)
                    metric("Weekly goal", symbol: "target", value: "\(Int((progress * 100).rounded()))%", progress: progress)
                        .accessibilityHint("This week, all projects")
                } else {
                    metric("Active days", symbol: "calendar", value: "\(snapshot.activeDays)")
                }
                metric("Tasks completed", symbol: "checkmark.circle", value: tasks.loadFailed ? "Unavailable" : "\(snapshot.tasksCompleted)")
                metric("Habit consistency", symbol: "chart.bar", value: habits.loadFailed ? "Unavailable" :
                    snapshot.habitsDue == 0 ? "—" : rate(snapshot.habitsCompleted, snapshot.habitsDue))
            }
            comparison(snapshot)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { WorkspaceGlass(radius: 12, emphasized: true) }
            if contentWidth >= 920 {
                HStack(alignment: .top, spacing: 20) {
                    trend(snapshot, height: 224).frame(width: (contentWidth - 20) * 0.56)
                    card { distribution(snapshot, compact: contentWidth < 1260) }.frame(width: (contentWidth - 20) * 0.44)
                }
            } else {
                trend(snapshot, height: 205)
                card { distribution(snapshot) }
            }
            card { StatsActivityGrid(snapshot: snapshot.focusActivity, availableWidth: contentWidth) }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 20) {
                    weekdayChart(snapshot).frame(minWidth: 330)
                    hourChart(snapshot).frame(minWidth: 330)
                }
                VStack(spacing: 20) { weekdayChart(snapshot); hourChart(snapshot) }
            }
        }
    }
    private func trend(_ snapshot: StatsSnapshot, height: CGFloat) -> some View {
        card {
            StatsBarChart(title: "Focus over time", points: snapshot.buckets.enumerated().map {
                .init(id: $0.offset, label: $0.element.label, seconds: $0.element.seconds, projects: $0.element.projects)
            }, plotHeight: height)
            if snapshot.total == 0 { Text("No recorded focus matches these dates and filters.").font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary) }
        }
    }
    private func weekdayChart(_ snapshot: StatsSnapshot) -> some View {
        card {
            StatsBarChart(title: "Focus by weekday", points: snapshot.weekdays.enumerated().map {
                .init(id: $0.offset, label: calendar.shortWeekdaySymbols[($0.offset + 1) % 7], seconds: $0.element)
            }, color: KeepTheme.Focus.pine)
        }
    }
    private func hourChart(_ snapshot: StatsSnapshot) -> some View {
        card {
            StatsBarChart(title: "Focus by hour", points: snapshot.todayHours.enumerated().map { .init(id: $0.offset, label: String(format: "%02d:00", $0.offset), seconds: $0.element) }, subtitle: todayCaption(snapshot))
            if snapshot.todayHours.allSatisfy({ $0 == 0 }) {
                Text("No recorded focus today matches these filters.").font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
            }
        }
    }
    private func todayCaption(_ snapshot: StatsSnapshot) -> String {
        guard let date = StatsSnapshot.date(snapshot.todayID, calendar: calendar) else { return "Today" }
        let formatter = DateFormatter()
        formatter.calendar = calendar; formatter.timeZone = calendar.timeZone; formatter.locale = calendar.locale
        formatter.dateFormat = "EEE, d MMM yyyy"
        return "Today · " + formatter.string(from: date)
    }
    private func distribution(_ snapshot: StatsSnapshot, compact: Bool = false) -> some View {
        StatsDistributionChart(rows: snapshot.distribution, showsTasks: model.query.projectID != nil, onSelect: { row in
            if let key = row.taskKey { model.query.taskKeys = [key] }
            else { model.query.projectID = row.projectID; model.query.taskKeys = nil }
        }, compact: compact)
    }

    private func projectCosts(_ snapshot: StatsSnapshot) -> some View {
        let costs = snapshot.projectCosts(projects: model.projects)
        let totals = Dictionary(grouping: costs, by: { $0.rate.currency })
        return card {
            Text("Estimated project cost").font(.system(size: 20, weight: .semibold))
            Text("Selected recorded sessions at each project’s current hourly rate. Currencies are totaled separately.")
                .font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary).fixedSize(horizontal: false, vertical: true)
            if costs.isEmpty {
                Text("Add an optional hourly rate in Edit project to see costs here.")
                    .font(.system(size: 14)).foregroundStyle(KeepTheme.Focus.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(totals.keys.sorted(), id: \.self) { currency in
                    let amount = totals[currency, default: []].reduce(Decimal.zero) { $0 + $1.amount }
                    Text("\(currency) · \(ProjectHourlyRate.formatted(amount, currency: currency))")
                        .font(.system(size: 20, weight: .semibold)).monospacedDigit().textSelection(.enabled)
                }
                ForEach(costs) { cost in
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            costLabel(cost); Spacer(minLength: 16); costAmount(cost)
                        }
                        VStack(alignment: .leading, spacing: 6) { costLabel(cost); costAmount(cost) }
                    }.padding(.vertical, 6).accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func costLabel(_ cost: ProjectCost) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(cost.name).font(.system(size: 15, weight: .medium)).fixedSize(horizontal: false, vertical: true)
            Text("\(TimesheetDuration.total(cost.seconds)) × \(ProjectHourlyRate.formatted(cost.rate.amount, currency: cost.rate.currency))/hour")
                .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func costAmount(_ cost: ProjectCost) -> some View {
        Text("\(cost.rate.currency) \(ProjectHourlyRate.formatted(cost.amount, currency: cost.rate.currency))")
            .font(.system(size: 16, weight: .medium)).monospacedDigit().textSelection(.enabled)
    }

    private func goal(_ snapshot: StatsSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            card {
                HStack(spacing: 16) {
                    if let minutes = preferences.weeklyFocusGoalMinutes, minutes > 0 {
                        GoalRing(fraction: snapshot.weeklyGoalSeconds / Double(minutes * 60), color: KeepTheme.Focus.pine)
                            .accessibilityLabel("Weekly focus goal")
                            .accessibilityValue((snapshot.weeklyGoalSeconds / Double(minutes * 60)).formatted(.percent))
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Weekly focus goal").font(.headline)
                        Text("This week · All projects").foregroundStyle(KeepTheme.Focus.secondary)
                        if let minutes = preferences.weeklyFocusGoalMinutes {
                            Text("\(TimesheetDuration.total(snapshot.weeklyGoalSeconds)) of \(TimesheetDuration.total(Double(minutes * 60)))")
                                .monospacedDigit()
                        }
                    }
                    Spacer()
                    Button(preferences.weeklyFocusGoalMinutes == nil ? "Set goal" : "Edit goal") { showsGoal = true }
                        .buttonStyle(WorkspaceGlassButton()).disabled(!preferences.canEdit)
                }
            }
            Text("Project targets").font(.system(size: 20, weight: .semibold))
                .accessibilityHint("This week, corrected Timesheet totals across all tasks, Monday to Sunday.")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 265, maximum: 440), spacing: 14, alignment: .top)], spacing: 14) {
                ForEach(workspace.projects.filter { model.query.projectID == nil || $0.id == model.query.projectID }) { project in
                    card {
                        HStack {
                            Image(systemName: "folder.fill").foregroundStyle(project.accent.calendarColors.edge)
                            Text(project.name).font(.headline).lineLimit(2).help(project.name)
                            Spacer()
                            Button(workspace.projectTargets[project.id] == nil ? "Set goals" : "Edit goals") { goalProject = project }
                                .buttonStyle(WorkspaceGlassButton()).disabled(!workspace.canTrack)
                                .accessibilityLabel("Weekly targets for \(project.name)")
                        }
                        if let targets = workspace.projectTargets[project.id] {
                            WeeklyTargetsProgress(targets: targets, amount: workspace.weeklyProjectSeconds(projectID: project.id) / 60,
                                                  color: project.accent.calendarColors.edge) { TimesheetDuration.total($0 * 60) }
                        }
                    }
                }
            }
        }
    }
    private func habitsContent(_ snapshot: StatsSnapshot) -> some View {
        card {
            Text("Habit consistency").font(.system(size: 20, weight: .semibold))
                .accessibilityHint("All habits, selected dates.")
            if let error = habits.persistenceError { issue(error) { habits.retryPersistence(); refresh() } }
            if !habits.loadFailed {
                if snapshot.habitsDue > 0 {
                    Text("\(rate(snapshot.habitsCompleted, snapshot.habitsDue)) · \(snapshot.habitsCompleted) of \(snapshot.habitsDue) check-ins")
                        .font(.system(size: 20, weight: .semibold))
                } else { Text("No check-ins due").foregroundStyle(KeepTheme.Focus.secondary) }
                ForEach(snapshot.habits) { habit in
                    HStack(spacing: 12) {
                        Image(systemName: habit.icon).foregroundStyle((HabitIcon(rawValue: habit.icon) ?? .checkmark).ink(in: environment)).frame(width: 24)
                        Text(habit.name).fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Text(habit.due == 0 ? "Not due" : "\(habit.completed)/\(habit.due) · \(rate(habit.completed, habit.due))")
                            .font(.system(size: 13)).monospacedDigit()
                    }.padding(.vertical, 6).accessibilityElement(children: .combine)
                    if let saved = habits.habits.first(where: { $0.id == habit.id }), let targets = saved.weeklyTargets {
                        WeeklyTargetsProgress(targets: targets, amount: Double(habits.weeklyAmount(for: saved)), color: saved.icon.ink(in: environment)) { amount in
                            saved.weeklyUnit == "minutes" ? TimesheetDuration.total(amount * 60) : "\(Int(amount)) \(saved.weeklyUnit)"
                        }.padding(.bottom, 12)
                    }
                }
            }
        }
    }
    private func tasksContent(_ snapshot: StatsSnapshot) -> some View {
        card {
            Text("Tasks completed").font(.system(size: 20, weight: .semibold))
                .accessibilityHint("All tasks assigned to selected dates. Current saved lists only; habit check-ins are counted separately.")
            if let error = tasks.persistenceError { issue(error) { tasks.retryPersistence(); refresh() } }
            if !tasks.loadFailed {
                Text(snapshot.tasksTotal == 0 ? "No saved tasks for these dates" : "\(snapshot.tasksCompleted) of \(snapshot.tasksTotal) complete · \(rate(snapshot.tasksCompleted, snapshot.tasksTotal))")
                    .font(.system(size: 20, weight: .semibold))
            }
        }
    }
    private func streaks(_ snapshot: StatsSnapshot) -> some View {
        card {
            Text("Current and best streaks").font(.system(size: 20, weight: .semibold))
            if workspace.canTrack { streakRow("Focus · selected filters", current: snapshot.currentStreak, best: snapshot.bestStreak) }
            if !habits.loadFailed {
                ForEach(snapshot.habits) { streakRow($0.name, current: $0.currentStreak, best: $0.bestStreak, unit: "check-ins") }
            }
        }
    }
    private func streakRow(_ name: String, current: Int, best: Int, unit: String = "days") -> some View {
        HStack { Text(name).fixedSize(horizontal: false, vertical: true); Spacer(); Text("\(current) / \(best) \(unit)").monospacedDigit() }
            .font(.system(size: 14)).padding(.vertical, 4).accessibilityElement(children: .combine)
            .accessibilityLabel("\(name), streak at range end: \(current) \(unit), best within range: \(best) \(unit)")
    }
    private func rate(_ done: Int, _ total: Int) -> String { "\(Int((Double(done) / Double(max(1, total)) * 100).rounded()))%" }
    private func comparison(_ snapshot: StatsSnapshot) -> some View {
        let difference = snapshot.total - snapshot.previousTotal
        let comparison = difference == 0 ? "Same focus time as previous period" :
            "\(TimesheetDuration.total(abs(difference))) \(difference < 0 ? "less" : "more") than previous period"
        return HStack(spacing: 16) {
            Text(comparison)
            Spacer(minLength: 0)
            if preferences.weeklyFocusGoalMinutes != nil { Text("Active days · \(snapshot.activeDays)") }
            Text("Daily average · \(TimesheetDuration.total(snapshot.average))").accessibilityHint("Per active day")
            Text("Pomodoros · \(snapshot.pomodorosAvailable ? String(snapshot.pomodoros) : "Unavailable")")
                .accessibilityHint("Completed focus intervals")
        }.font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true)
    }

    private func metric(_ title: String, symbol: String, value: String, progress: Double? = nil) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.system(size: 15, weight: .medium))
            Text(value).font(.system(size: 32, weight: .regular)).keepNumber(value).monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
        }.frame(maxWidth: .infinity, minHeight: 68, alignment: .topLeading)
            .padding(16)
            .overlay(alignment: .bottom) {
                if let progress {
                    GeometryReader { bounds in
                        Capsule().fill(KeepTheme.Focus.ink.opacity(0.08))
                        Capsule().fill(LinearGradient(colors: [KeepTheme.Focus.pine, FocusProject.Accent.fern.calendarColors.edge],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: bounds.size.width * min(1, max(0, progress)))
                            .keepMotion(KeepMotion.progress, value: progress)
                    }
                    .frame(height: 5).padding(.horizontal, 16).padding(.bottom, 10)
                    .accessibilityHidden(true)
                }
            }
            .background { WorkspaceGlass(radius: 16, emphasized: true) }.accessibilityElement(children: .combine)
    }
    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content).frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background { WorkspaceGlass(radius: 16, emphasized: true) }
    }
    private func issue(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            Button("Retry", action: retry).buttonStyle(WorkspaceGlassButton())
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(KeepTheme.highlight, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview("Stats") {
    AppShellView(initialTab: .stats, workspace: StatsPreviewData.workspace(), habits: StatsPreviewData.habits())
        .frame(width: 1000, height: 900)
}
