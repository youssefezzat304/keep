import SwiftUI

/// A shared browsed week and mounted Timesheet, Calendar, and Projects viewports.
struct DashboardView: View {
    @Namespace private var selectionMotion
    let workspace: WorkspaceModel
    let isVisible: Bool
    @State private var model = DashboardQueryModel()
    private let preferences: AppPreferences?
    private let wallpapers: WallpaperLibrary?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var sheetHeight: CGFloat = 340
    @State private var localPage: DashboardPage
    private var page: DashboardPage { preferences?.dashboardPage ?? localPage }
    @FocusState private var focusedPage: DashboardPage?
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
        self.wallpapers = wallpapers
        _localPage = State(initialValue: initialPage)
    }

    private var week: TimesheetWeek {
        let date = workspace.calendar.date(byAdding: .weekOfYear, value: weekOffset, to: workspace.today) ?? workspace.today
        return TimesheetWeek(containing: date, calendar: workspace.calendar)
    }

    var body: some View {
        GeometryReader { viewport in
            let compact = viewport.size.width < 820
            VStack(spacing: compact ? 12 : 18) {
                HStack {
                    Text("Dashboard").font(.system(size: compact ? 27 : 34, weight: .bold))
                    Spacer(minLength: 8)
                    pagePicker
                }
                .padding(.horizontal, compact ? 6 : 18)
                panel
                if page != .calendar { Spacer(minLength: 0) }
            }
            .padding(compact ? 12 : 20)
            .background { landscape(size: viewport.size) }
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .tint(KeepTheme.Focus.pine)
    }

    private func landscape(size: CGSize) -> some View {
        ZStack(alignment: .bottom) {
            KeepTheme.Focus.canvas
            Group {
                if let preferences, let wallpapers, preferences.wallpaperSource != .forest, let image = wallpapers.image {
                    Image(nsImage: image).resizable()
                } else {
                    Image("FocusForest").resizable()
                }
            }
            .scaledToFill()
            .frame(width: size.width, height: size.height * 0.8)
            .clipped()
            .overlay(LinearGradient(colors: [KeepTheme.Focus.canvas, .clear, .clear], startPoint: .top, endPoint: .bottom))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var panel: some View {
        VStack(spacing: 12) {
            if page != .projects {
                ViewThatFits(in: .horizontal) {
                    HStack { weekPicker; Spacer(minLength: 12); weekSummary }
                    VStack(alignment: .leading) { weekPicker; weekSummary }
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
            Divider()
            footerActions
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background {
            let shape = RoundedRectangle(cornerRadius: 20)
            if reduceTransparency || contrast == .increased {
                shape.fill(KeepTheme.Focus.canvas)
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(KeepTheme.Focus.canvas.opacity(0.35)))
                    .overlay(WorkspaceGlassBorder(shape: shape, solid: false))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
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

    private var footerActions: some View {
        HStack(spacing: 12) {
            if page == .calendar {
                Button { showsEntryCreation = true } label: { Label("Add entry", systemImage: "plus") }
                    .disabled(!workspace.canTrack)
            } else {
                Button { if page == .timesheet { showsProjectPicker = true } else { showsProjectCreation = true } } label: {
                    Label("Add project", systemImage: "plus")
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
        .buttonStyle(.plain)
        .foregroundStyle(KeepTheme.Focus.pine)
        .font(.system(size: 16, weight: .medium))
        .frame(minHeight: 36)
    }

    private func zoomButton(_ symbol: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 12, weight: .medium)).frame(width: 20, height: 20) }
            .buttonStyle(.bordered).disabled(disabled)
            .accessibilityLabel(label).help(label)
    }

    private var status: some View {
        Label(page == .projects ? "\(workspace.projects.count) projects" : workspace.isRecording() ? "Recording time" : "Recorded time",
              systemImage: page == .projects ? "folder" : workspace.isRecording() ? "record.circle" : "clock")
            .font(.system(size: 11, weight: .medium))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .foregroundStyle(KeepTheme.Focus.secondary)
            .fixedSize()
    }

    private func select(_ destination: DashboardPage) {
        if let preferences { preferences.dashboardPage = destination }
        else { localPage = destination }
    }

    private func pageButton(_ destination: DashboardPage) -> some View {
        let selected = page == destination
        return Button { select(destination) } label: {
            HStack(spacing: 7) {
                Image(systemName: destination.symbol)
                    .foregroundStyle(selected ? KeepTheme.Focus.pine : KeepTheme.Focus.ink)
                Text(destination.title)
                    .underline(focusedPage == destination)
            }
            .font(.system(size: 14, weight: selected ? .semibold : .regular))
            .padding(.horizontal, 12).frame(height: 32)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 7).fill(KeepTheme.Focus.canvas)
                        .matchedGeometryEffect(id: "page", in: selectionMotion)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focused($focusedPage, equals: destination)
        .focusEffectDisabled()
        .onKeyPress(keys: [.space, .return]) { _ in
            select(destination)
            return .handled
        }
        .accessibilityLabel("Dashboard \(destination.title)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var pagePicker: some View {
        HStack(spacing: 4) {
            ForEach(DashboardPage.allCases) { destination in
                pageButton(destination)
            }
        }
        .padding(4)
        .background(KeepTheme.Focus.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Dashboard view")
        .keepMotion(KeepMotion.selection, value: page)
    }

    private var weekPicker: some View {
        let days = week.days
        let start = days.first?.date ?? workspace.today
        return DateRangeNavigation(
            start: start, endDay: days.last?.date ?? start, calendar: workspace.calendar,
            unit: "week", pickerLabel: "Choose a week", canMoveForward: weekOffset < 0,
            move: { weekOffset += $0 },
            chooseDates: { showsWeekPicker = true },
            returnToThisWeek: weekOffset == 0 ? nil : { weekOffset = 0 }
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

    private var weekSummary: some View {
        let showsSessions = page == .calendar
        let count = showsSessions ? model.projection.sessionProjectCount : model.projection.projects.count
        return HStack(spacing: 14) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(showsSessions ? "Session time" : "Week total").font(.system(size: 14))
                Text("\(count) \(count == 1 ? "project" : "projects")").font(.system(size: 11))
            }
            .foregroundStyle(KeepTheme.Focus.secondary)
            Text(TimesheetDuration.total(showsSessions ? model.projection.sessionTotal : model.projection.total))
                .font(.system(size: 34, weight: .thin)).monospacedDigit()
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
