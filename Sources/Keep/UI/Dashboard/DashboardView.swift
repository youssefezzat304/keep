import SwiftUI

/// A shared browsed week and mounted Timesheet, Calendar, and Projects viewports.
struct DashboardView: View {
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
    @State private var showsProjectCreation = false
    @State private var showsProjectPicker = false
    @State private var showsEntryCreation = false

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
                    .padding(.bottom, page == .calendar ? max(0, (viewport.size.height - 660) * 0.26) : 0)
                Spacer(minLength: 0)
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
            .frame(width: size.width, height: max(size.height * 0.56, page == .timesheet ? size.height - sheetHeight - 80 : 0))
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
                .allowsHitTesting(page == .timesheet)
                .accessibilityHidden(page != .timesheet)

                DashboardCalendarView(week: week, workspace: workspace, projection: model.projection)
                    .accessibilityElement(children: page == .calendar ? .contain : .ignore)
                    .opacity(page == .calendar ? 1 : 0)
                    .allowsHitTesting(page == .calendar)
                    .accessibilityHidden(page != .calendar)

                DashboardProjectsView(workspace: workspace)
                    .accessibilityElement(children: page == .projects ? .contain : .ignore)
                    .opacity(page == .projects ? 1 : 0)
                    .allowsHitTesting(page == .projects)
                    .accessibilityHidden(page != .projects)
            }
            .frame(maxWidth: .infinity, maxHeight: page == .timesheet ? sheetHeight : .infinity)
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
                // Anchor the prepared blur to the panel so even a one-row week overlaps the forest.
                ZStack {
                    KeepTheme.Focus.canvas
                    if let wash = wallpapers?.backdrop(for: preferences?.wallpaperSource ?? .forest) {
                        GeometryReader { panel in
                            Image(nsImage: wash).resizable().interpolation(.high)
                                .frame(width: panel.size.width, height: panel.size.height * 1.48)
                        }
                    } else {
                        Image("FocusForest").resizable().blur(radius: 32, opaque: true)
                    }
                    LinearGradient(stops: [
                        .init(color: KeepTheme.Focus.canvas, location: 0),
                        .init(color: KeepTheme.Focus.canvas.opacity(0.94), location: 0.34),
                        .init(color: KeepTheme.Focus.canvas.opacity(0.64), location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .clipShape(shape)
                .overlay(shape.strokeBorder(.white.opacity(0.8), lineWidth: 1.5))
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
                let targetWeek = TimesheetWeek(containing: entry.start, calendar: workspace.calendar)
                let currentWeek = TimesheetWeek(containing: workspace.today, calendar: workspace.calendar)
                if let current = currentWeek.days.first?.date, let target = targetWeek.days.first?.date {
                    weekOffset = (workspace.calendar.dateComponents([.day], from: current, to: target).day ?? 0) / 7
                }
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
            }
            if page != .calendar {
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
            status
        }
        .buttonStyle(.plain)
        .foregroundStyle(KeepTheme.Focus.pine)
        .font(.system(size: 16, weight: .medium))
        .frame(minHeight: 36)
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
            }
            .font(.system(size: 14, weight: selected ? .semibold : .regular))
            .padding(.horizontal, 12).frame(height: 32)
            .background(selected ? KeepTheme.Focus.canvas : .clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focused($focusedPage, equals: destination)
        .focusEffectDisabled()
        .overlay {
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(focusedPage == destination ? KeepTheme.Focus.pine : .clear, lineWidth: 2)
                .allowsHitTesting(false)
        }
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
    }

    private var weekPicker: some View {
        HStack(spacing: 10) {
            weekArrow("chevron.left", label: "Previous week", offset: -1)
            VStack(alignment: .leading, spacing: 2) {
                Text(week.range).font(.system(size: 16, weight: .medium))
                Text(week.number).font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
            }
            weekArrow("chevron.right", label: "Next week", offset: 1)
            Button { weekOffset = 0 } label: {
                Text("Today").padding(.horizontal, 10).padding(.vertical, 5).contentShape(Rectangle())
            }
                .buttonStyle(.plain)
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(KeepTheme.Focus.secondary).allowsHitTesting(false) }
                .accessibilityLabel("This week").help("Return to this week")
        }
        .fixedSize()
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

    private func weekArrow(_ symbol: String, label: String, offset: Int) -> some View {
        Button { weekOffset += offset } label: {
            Image(systemName: symbol).font(.system(size: 14, weight: .medium)).frame(width: 24, height: 32)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label).help(label)
    }
}

#Preview("Dashboard calendar") {
    DashboardView(workspace: TimesheetPreviewData.workspace(), initialPage: .calendar)
        .frame(width: 1000, height: 820)
}
