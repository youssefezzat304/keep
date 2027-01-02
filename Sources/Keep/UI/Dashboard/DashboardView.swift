import SwiftUI

extension EnvironmentValues {
    @Entry var dashboardScale: CGFloat = 1
}

/// A shared browsed week and mounted Timesheet, Calendar, and Projects viewports.
struct DashboardView: View {
    let workspace: WorkspaceModel
    let isVisible: Bool
    @State private var model = DashboardQueryModel()
    private let preferences: AppPreferences?
    @State private var sheetHeight: CGFloat = 340
    @State private var localPage: DashboardPage
    private var page: DashboardPage { preferences?.dashboardPage ?? localPage }
    @State private var weekOffset = 0
    @State private var showsWeekPicker = false
    @State private var showsProjectCreation = false
    @State private var showsProjectPicker = false
    @State private var showsEntryCreation = false
    @State private var hourHeight: CGFloat = 72

    init(workspace: WorkspaceModel, preferences: AppPreferences? = nil, wallpapers: WallpaperLibrary? = nil, initialPage: DashboardPage = .timesheet, isVisible: Bool = true) {
        self.workspace = workspace
        self.isVisible = isVisible
        self.preferences = preferences
        _localPage = State(initialValue: initialPage)
    }

    private var week: TimesheetWeek {
        let date = workspace.calendar.date(byAdding: .weekOfYear, value: weekOffset, to: workspace.today) ?? workspace.today
        return TimesheetWeek(containing: date, calendar: workspace.calendar)
    }

    var body: some View {
        GeometryReader { viewport in
            let compact = viewport.size.width < 820
            let scale = min(1.35, max(1, min(viewport.size.width / 1100, viewport.size.height / 760)))
            VStack(spacing: compact ? 12 : 18 * scale) {
                HStack {
                    Text("Dashboard").font(.system(size: compact ? 28 : 40 * scale, weight: .black))
                    Spacer(minLength: 8)
                    pagePicker
                }
                .padding(.horizontal, compact ? 6 : 18)
                panel(scale: scale)
                if page != .calendar { Spacer(minLength: 0) }
            }
            .environment(\.dashboardScale, scale)
            .padding(compact ? 12 : 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(ButterInk.paper)
        }
        .foregroundStyle(ButterInk.ink)
        .tint(ButterInk.ink)
    }

    private func panel(scale: CGFloat) -> some View {
        VStack(spacing: 12) {
            if page != .projects {
                ViewThatFits(in: .horizontal) {
                    HStack { weekPicker; Spacer(minLength: 12); weekSummary(scale: scale) }
                    VStack(alignment: .leading) { weekPicker; weekSummary(scale: scale) }
                }
            }
            ZStack(alignment: .topLeading) {
                KeepScrollView {
                    TimesheetView(workspace: workspace, week: week, projection: model.projection)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .padding(.bottom, 4)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { sheetHeight = $0 }
                }
                // Ignoring inactive children also keeps nested native scroll controls out of the AX tree.
                .accessibilityElement(children: page == .timesheet ? .contain : .ignore)
                .opacity(page == .timesheet ? 1 : 0)
                .keepMotion(KeepMotion.page, value: page)
                .allowsHitTesting(page == .timesheet)
                .accessibilityHidden(page != .timesheet)

                DashboardCalendarView(week: week, workspace: workspace, projection: model.projection, hourHeight: hourHeight)
                    .environment(\.keepPageVisible, isVisible && page == .calendar)
                    .accessibilityElement(children: page == .calendar ? .contain : .ignore)
                    .opacity(page == .calendar ? 1 : 0)
                    .keepMotion(KeepMotion.page, value: page)
                    .allowsHitTesting(page == .calendar)
                    .accessibilityHidden(page != .calendar)

                DashboardProjectsView(workspace: workspace)
                    .accessibilityElement(children: page == .projects ? .contain : .ignore)
                    .opacity(page == .projects ? 1 : 0)
                    .keepMotion(KeepMotion.page, value: page)
                    .allowsHitTesting(page == .projects)
                    .accessibilityHidden(page != .projects)
            }
            .frame(maxWidth: .infinity, maxHeight: page == .timesheet ? sheetHeight : .infinity)
            .keepSlide(weekOffset)
            ButterInk.ink.frame(height: 1)
            footerActions(scale: scale)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18 * scale)
        .inkPanel(ButterInk.paper, radius: 16, depth: 5)
        .sheet(isPresented: $showsProjectCreation) {
            ProjectEditorDialog(usedColors: Set(workspace.projects.map(\.accent))) { name, accent, rate in
                let project = try workspace.createProject(name: name, accent: accent, hourlyRate: rate)
                if page == .timesheet { workspace.addProject(project, on: week.days.first?.date ?? workspace.today) }
            }
        }
        .sheet(isPresented: $showsEntryCreation) {
            CalendarEntryDialog(workspace: workspace, initialDate: week.days.contains(where: { workspace.calendar.isDate($0.date, inSameDayAs: workspace.today) }) ? workspace.today : min(week.days.first?.date ?? workspace.today, workspace.today)) { entry in
                showWeek(containing: entry.start)
            }
        }
        .task(id: isVisible) { refresh() }
        .onChange(of: week.dayIDs) { _, _ in refresh() }
        .onChange(of: workspace.readIndex.revision) { _, _ in refresh() }
        .onChange(of: workspace.calendar.timeZone) { _, _ in refresh() }
        .onChange(of: workspace.calendar.locale) { _, _ in refresh() }
    }

    private func footerActions(scale: CGFloat) -> some View {
        HStack(spacing: 12) {
            if page == .calendar {
                Button { showsEntryCreation = true } label: { Label("Add entry", systemImage: "plus").padding(.horizontal, 16).frame(height: 42 * scale) }
                    .disabled(!workspace.canTrack)
            } else {
                Button { if page == .timesheet { showsProjectPicker = true } else { showsProjectCreation = true } } label: {
                    Label("Add project", systemImage: "plus").padding(.horizontal, 16).frame(height: 42 * scale)
                }
                .disabled(!workspace.canTrack || (page == .projects && !workspace.canCreateProject))
                .help(page == .timesheet || workspace.canCreateProject ? "Add project" : "All 30 project colors are assigned")
                .popover(isPresented: $showsProjectPicker, arrowEdge: .bottom) {
                    ProjectPicker(projects: workspace.projects, selectedProject: nil, onCreate: workspace.canCreateProject ? {
                        showsProjectPicker = false
                        showsProjectCreation = true
                    } : nil) { project in
                        workspace.addProject(project ?? .unassigned, on: week.days.first?.date ?? workspace.today)
                        showsProjectPicker = false
                    }
                }
            }
            Spacer()
            if page == .calendar {
                zoomButton("minus", label: "Zoom out calendar", disabled: hourHeight <= 48) { hourHeight = max(48, hourHeight - 12) }
                zoomButton("plus", label: "Zoom in calendar", disabled: hourHeight >= 108) { hourHeight = min(108, hourHeight + 12) }
            } else {
                status
            }
        }
        .buttonStyle(InkButtonStyle(primary: true))
        .foregroundStyle(ButterInk.ink)
        .font(.system(size: 18 * scale, weight: .heavy))
        .frame(minHeight: 36)
    }

    private func zoomButton(_ symbol: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 16, weight: .medium)).frame(width: 20, height: 20) }
            .buttonStyle(InkButtonStyle()).disabled(disabled)
            .accessibilityLabel(label).help(label)
    }

    private var status: some View {
        Label(page == .projects ? "\(workspace.projects.count) projects" : workspace.isRecording() ? "Recording time" : "Recorded time",
              systemImage: page == .projects ? "folder" : workspace.isRecording() ? "record.circle" : "clock")
            .font(.system(size: 15, weight: .bold))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .foregroundStyle(ButterInk.ink)
            .fixedSize()
    }

    private func select(_ destination: DashboardPage) {
        if let preferences { preferences.dashboardPage = destination }
        else { localPage = destination }
    }

    private var pagePicker: some View {
        WorkspacePagePicker(label: "Dashboard", pages: DashboardPage.allCases, page: page,
                            title: \.title, symbol: \.symbol, select: select, usesInk: true)
    }

    private var weekPicker: some View {
        let days = week.days
        let start = days.first?.date ?? workspace.today
        return DateRangeNavigation(
            start: start, endDay: days.last?.date ?? start, calendar: workspace.calendar,
            unit: "week", pickerLabel: "Choose a week", canMoveForward: weekOffset < 0,
            move: { weekOffset += $0 },
            chooseDates: { showsWeekPicker = true },
            returnToThisWeek: weekOffset == 0 ? nil : { weekOffset = 0 }, usesInk: true
        )
        .popover(isPresented: $showsWeekPicker) {
            TaskDatePicker(date: weekOffset == 0 ? workspace.today : start, calendar: workspace.calendar,
                           confirmationTitle: "Show week", latestDate: workspace.today) { date in
                showWeek(containing: date)
                showsWeekPicker = false
            }
        }
    }

    private func showWeek(containing date: Date) {
        let calendar = workspace.calendar
        guard let current = TimesheetWeek(containing: workspace.today, calendar: calendar).days.first?.date,
              let target = TimesheetWeek(containing: date, calendar: calendar).days.first?.date else { return }
        weekOffset = (calendar.dateComponents([.day], from: current, to: target).day ?? 0) / 7
    }

    private func weekSummary(scale: CGFloat) -> some View {
        let showsSessions = page == .calendar
        let count = showsSessions ? model.projection.sessionProjectCount : model.projection.projects.count
        return HStack(spacing: 14) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(showsSessions ? "Session time" : "Week total").font(.system(size: 17 * scale, weight: .heavy))
                Text("\(count) \(count == 1 ? "project" : "projects")").font(.system(size: 14 * scale, weight: .semibold))
            }
            .foregroundStyle(ButterInk.ink)
            Text(TimesheetDuration.total(showsSessions ? model.projection.sessionTotal : model.projection.total))
                .font(.system(size: 38 * scale, weight: .black)).monospacedDigit()
        }
        .fixedSize().accessibilityElement(children: .combine)
    }

    private func refresh() {
        guard isVisible else { return }
        model.refresh(week: week, index: workspace.readIndex, calendar: workspace.calendar)
    }
}

#Preview("Dashboard calendar") {
    DashboardView(workspace: TimesheetPreviewData.workspace(), initialPage: .calendar)
        .frame(width: 1000, height: 820)
}
