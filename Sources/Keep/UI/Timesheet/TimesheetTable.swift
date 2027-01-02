import SwiftUI

struct TimesheetTable: View {
    @Environment(\.dashboardScale) private var scale
    let workspace: WorkspaceModel
    let week: TimesheetWeek
    let projection: WeeklyProjection
    @State private var review: TimesheetRemoval?
    @State private var needsReview = false
    private var projectWidth: CGFloat { 188 * scale + (scale - 1) * 112 }
    private var totalWidth: CGFloat { 92 * scale }
    private var removeWidth: CGFloat { 36 * scale }
    private var headerHeight: CGFloat { 68 * scale }
    private var rowHeight: CGFloat { 52 * scale }
    private var totalHeight: CGFloat { 54 * scale }

    private var projects: [FocusProject] { projection.projects }

    var body: some View {
        GeometryReader { geometry in
            let tableWidth = max(858, geometry.size.width)
            let dayWidth = (tableWidth - projectWidth - totalWidth - removeWidth) / 7

            KeepScrollView(.horizontal) {
                VStack(spacing: 0) {
                    header(dayWidth: dayWidth)
                    divider
                    ForEach(projects) { project in
                        projectRow(project, dayWidth: dayWidth)
                        divider
                    }
                    if projects.isEmpty {
                        VStack(spacing: 9) {
                            Text("No time recorded this week").font(.headline)
                            Text("Choose a project and start a timer, or add a project to enter time.")
                                .font(.system(size: 13))
                                .foregroundStyle(KeepTheme.Focus.secondary)
                        }
                        .frame(width: geometry.size.width, height: 130)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    totals(dayWidth: dayWidth)
                }
                .frame(width: tableWidth)
                .keepMotion(KeepMotion.expand, value: projects.map(\.id))
            }
            .scrollIndicators(.visible)
        }
        .frame(height: headerHeight + rowHeight * CGFloat(projects.count) + totalHeight + CGFloat(projects.count + 1) + (projects.isEmpty ? 130 : 0))
        .onChange(of: week.dayIDs) { review = nil }
        .onChange(of: workspace.readIndex.epoch) { review = nil }
        .sheet(isPresented: Binding(get: { review != nil }, set: { if !$0 { review = nil } })) {
            if let row = review {
                let live = workspace.isRecording(at: workspace.displayInstant) &&
                    (workspace.selectedProject ?? .unassigned).id == row.project.id &&
                    row.dayIDs.contains(TimesheetWeek.dayID(for: workspace.today, calendar: workspace.calendar))
                ClearWeekDialog(row: row, live: live, canClear: workspace.canTrack, needsReview: needsReview, cancel: { review = nil }) {
                    review = workspace.requestTimesheetClear(row.project, dayIDs: week.dayIDs, confirmed: row)
                    needsReview = review != nil
                }
                .onChange(of: workspace.readIndex.revision) {
                    if live { review = workspace.timesheetRow(row.project, dayIDs: row.dayIDs) }
                }
            }
        }
        .accessibilityLabel("Weekly timesheet. Choose a time to view or add entries. Scroll horizontally for all seven days on smaller windows.")
    }

    private func header(dayWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text("Project").frame(width: projectWidth, alignment: .leading)
            ForEach(week.days) { day in
                DashboardDayHeader(day: day, isToday: isToday(day))
                    .frame(width: dayWidth, height: headerHeight)
                    .background(dayFill(day))
            }
            Text("Total").frame(width: totalWidth, alignment: .trailing).padding(.trailing, removeWidth)
        }
        .font(.system(size: 16 * scale, weight: .heavy))
        .frame(height: headerHeight)
    }

    private func projectRow(_ project: FocusProject, dayWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 11) {
                DashboardFolder(project: project).font(.system(size: 19 * scale))
                Text(project.name).font(.system(size: 16 * scale, weight: .heavy))
                    .lineLimit(1).help(project.name)
            }
            .frame(width: projectWidth, alignment: .leading)

            ForEach(week.days) { day in
                TimesheetTimeCell(
                    seconds: projection.seconds(projectID: project.id, dayID: day.id),
                    workspace: workspace,
                    project: project,
                    day: day,
                    canEdit: workspace.canTrack
                )
                .frame(width: dayWidth - 4)
                .frame(width: dayWidth, height: rowHeight)
                .background(dayFill(day))
            }

            Text(TimesheetDuration.gridValue(projection.rowTotals[project.id, default: 0]))
                .font(.system(size: 16 * scale, weight: .heavy))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                .frame(width: totalWidth, alignment: .trailing)
                .accessibilityLabel("\(project.name) total: \(TimesheetDuration.clock(projection.rowTotals[project.id, default: 0]))")

            let hasData = projection.rowTotals[project.id, default: 0] > 0 ||
                projection.calendarBlocksByDay.values.contains { blocks in blocks.contains { $0.project.id == project.id } }
            let request = {
                needsReview = false
                review = workspace.requestTimesheetClear(project, dayIDs: week.dayIDs)
            }
            Group {
                if hasData {
                    DashboardRowMenu(action: "Clear this week’s entries…", project: project, onSelect: request)
                } else {
                    RemoveRowButton(label: "Remove empty row for \(project.name) this week", subtle: true, action: request)
                }
            }
            .disabled(!workspace.canTrack)
            .frame(width: removeWidth)
        }
        .frame(height: rowHeight)
    }

    private func totals(dayWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text("Daily total")
                .font(.system(size: 17 * scale, weight: .heavy))
                .frame(width: projectWidth, alignment: .leading)

            ForEach(week.days) { day in
                Text(TimesheetDuration.gridValue(projection.dayTotals[day.id, default: 0]))
                    .font(.system(size: 16 * scale, weight: .heavy))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                    .frame(width: dayWidth, height: totalHeight)
                    .background(dayFill(day))
                    .accessibilityLabel("\(day.label) total: \(TimesheetDuration.clock(projection.dayTotals[day.id, default: 0]))")
            }

            Text(TimesheetDuration.gridValue(projection.total))
                .font(.system(size: 18 * scale, weight: .bold))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                .foregroundStyle(ButterInk.ink)
                .frame(width: totalWidth, alignment: .trailing)
                .padding(.trailing, removeWidth)
                .accessibilityLabel("Week total: \(TimesheetDuration.clock(projection.total))")
        }
        .frame(height: totalHeight)
    }

    private func isToday(_ day: TimesheetDay) -> Bool {
        workspace.calendar.isDate(day.date, inSameDayAs: workspace.today)
    }

    private func dayFill(_ day: TimesheetDay) -> Color {
        isToday(day) ? ButterInk.butter.opacity(0.38) : .clear
    }

    private var divider: some View {
        ButterInk.ink.opacity(0.7).frame(height: 1)
    }
}

extension TimesheetDuration {
    /// Keep sub-minute precision when it matters, including short running sessions.
    static func gridValue(_ seconds: TimeInterval) -> String {
        guard seconds > 0 else { return "—" }
        let value = clock(seconds)
        return value.hasSuffix(":00") && seconds >= 60 ? String(value.dropLast(3)) : value
    }
}

#Preview {
    let workspace = TimesheetPreviewData.workspace()
    let week = TimesheetWeek(containing: .now)
    TimesheetTable(workspace: workspace, week: week, projection: WeeklyProjection(days: week.dayIDs, index: workspace.readIndex))
        .padding().frame(width: 950).background(KeepTheme.paper)
}
