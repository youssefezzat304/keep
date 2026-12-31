import SwiftUI

struct DashboardCalendarView: View {
    let week: TimesheetWeek
    let workspace: WorkspaceModel
    let projection: WeeklyProjection
    private var today: Date { workspace.today }
    private var calendar: Calendar { workspace.calendar }
    private func total(on dayID: String) -> TimeInterval { projection.sessionDayTotals[dayID, default: 0] }
    let hourHeight: CGFloat
    @State private var selection: Selection?
    private enum Selection: Identifiable {
        case session(RecordedSession)
        case timeline(FocusProject, TimesheetDay)

        var id: String {
            switch self {
            case .session(let session): "session/" + session.id
            case .timeline(let project, let day): "timeline/\(project.id)/\(day.id)"
            }
        }
    }
    private let gutter: CGFloat = 62

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { viewport in
                let width = max(viewport.size.width, 846)
                let fadeHeight = min(72, viewport.size.height * 0.14)
                let column = (width - gutter) / 7
                KeepScrollView(.horizontal) {
                    VStack(spacing: 0) {
                        dayHeaders(columnWidth: column)
                        ScrollViewReader { reader in
                            KeepScrollView(.vertical) {
                                timeline(width: width, columnWidth: column)
                                    .padding(.bottom, fadeHeight)
                                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                            }
                            .onAppear { reader.scrollTo("hour-8", anchor: .top) }
                        }
                    }
                    .frame(width: width)
                    // One continuous grid behind the fixed header and scrollable entries.
                    .background { dayColumns(columnWidth: column) }
                    // Fade only the grid so the panel's glass continues through the footer.
                    .mask(alignment: .bottom) {
                        VStack(spacing: 0) {
                            Color.white
                            LinearGradient(
                                colors: [.white, .white.opacity(0.96), .white.opacity(0.84),
                                         .white.opacity(0.64), .white.opacity(0.36),
                                         .white.opacity(0.16), .white.opacity(0.04), .clear],
                                startPoint: .top, endPoint: .bottom
                            )
                            .frame(height: fadeHeight)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Weekly recorded entries")
            .overlay(alignment: .top) {
                if !projection.hasSessions {
                    VStack(spacing: 6) {
                        Text("No entries this week").font(.headline)
                        Text("Start a timer or add an entry to fill your calendar.")
                    }
                    .padding(12)
                    .background(KeepTheme.Focus.canvas, in: RoundedRectangle(cornerRadius: 10))
                    .padding(.top, 94)
                    .allowsHitTesting(false)
                }
            }
        }
        .sheet(item: $selection) { selected in
            switch selected {
            case .session(let session): CalendarSessionDetail(workspace: workspace, selectedSession: session)
            case .timeline(let project, let day):
                TimesheetDaySessions(workspace: workspace, project: project, day: day)
            }
        }
    }

    private func dayHeaders(columnWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: gutter, height: 72)
            ForEach(week.days) { day in
                let isToday = calendar.isDate(day.date, inSameDayAs: today)
                DashboardDayHeader(day: day, isToday: isToday, total: total(on: day.id))
                    .frame(width: columnWidth, height: 72)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted, calendar: calendar, timeZone: calendar.timeZone)))
                .accessibilityValue("Recorded time: \(TimesheetDuration.total(total(on: day.id)))\(isToday ? ", today" : "")")
            }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(KeepTheme.Focus.secondary.opacity(0.22)).frame(height: 1) }
    }

    private func dayColumns(columnWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: gutter)
            ForEach(week.days) { day in
                Rectangle().fill(calendar.isDate(day.date, inSameDayAs: today) ? KeepTheme.Focus.todayColumn : .clear)
                    .frame(width: columnWidth)
                    .overlay(alignment: .leading) { KeepTheme.Focus.secondary.opacity(0.18).frame(width: 1) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func timeline(width: CGFloat, columnWidth: CGFloat) -> some View {
        let days = week.days.map { day in
            CalendarProjectBlock.placements(projection.calendarBlocksByDay[day.id, default: []], hourHeight: Double(hourHeight))
        }
        let height = days.compactMap { $0.last.map { $0.top + $0.height } }.max() ?? 0
        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { hour in
                    HStack(alignment: .top, spacing: 0) {
                        Text(String(format: "%02d:00", hour))
                            .font(.system(size: 12)).monospacedDigit().foregroundStyle(KeepTheme.Focus.secondary)
                            .frame(width: gutter, alignment: .center).padding(.top, 4)
                        VStack(spacing: 0) {
                            Rectangle().fill(KeepTheme.Focus.secondary.opacity(0.2)).frame(height: 1)
                            Spacer()
                            Rectangle().fill(KeepTheme.Focus.secondary.opacity(0.07)).frame(height: 1)
                            Spacer()
                        }
                    }
                    .frame(height: hourHeight)
                    .id("hour-\(hour)")
                }
            }
            .accessibilityHidden(true)
            ForEach(week.days.indices, id: \.self) { dayIndex in
                ForEach(days[dayIndex]) { placement in
                    let block = placement.block
                    Button {
                        if block.sessions.count == 1, let session = block.sessions.first { selection = .session(session) }
                        else { selection = .timeline(block.project, week.days[dayIndex]) }
                    } label: {
                        CalendarProjectBlockView(block: block, hourHeight: hourHeight, top: placement.top, visibleHeight: placement.visibleHeight)
                            .frame(width: columnWidth - 10, height: placement.height)
                    }
                    .buttonStyle(CalendarBlockStyle())
                    .keepReveal(scale: 0.97)
                    .offset(x: gutter + CGFloat(dayIndex) * columnWidth + 5, y: placement.top)
                    .accessibilityLabel("\(block.project.name): \(block.titles.joined(separator: ", "))")
                    .accessibilityValue("\(week.days[dayIndex].label), \(block.startTime) to \(block.endTime), \(block.sessions.count) entries, \(TimesheetDuration.clock(block.seconds)) recorded, \(block.gaps.count) gaps")
                    .help(blockHelp(block))
                }
            }
        }
        .frame(width: width, height: max(height, hourHeight * 24), alignment: .topLeading)
    }

    private func blockHelp(_ block: CalendarProjectBlock) -> String {
        let action = block.sessions.count == 1 ? "Edit or delete this recorded session" :
            "Open this project’s timeline for the day"
        return "\(block.project.name) · \(block.titles.joined(separator: ", "))\n\(block.startTime) – \(block.endTime) · \(TimesheetDuration.clock(block.seconds))\n\(action)"
    }
}

private struct CalendarBlockStyle: ButtonStyle {
    @State private var hovered = false
    @Environment(\.isFocused) private var focused
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(focused ? KeepTheme.Focus.pine : hovered ? KeepTheme.Focus.ink.opacity(0.36) : .clear, lineWidth: focused ? 2 : 1) }
            .opacity(configuration.isPressed ? 0.75 : 1)
            .onHover { hovered = $0 }
            .keepMotion(KeepMotion.hover, value: hovered)
    }
}

struct CalendarSessionDetail: View {
    let workspace: WorkspaceModel
    let selectedSession: RecordedSession
    private var session: RecordedSession {
        _ = workspace.readIndex.revision
        return workspace.readIndex.sessions[selectedSession.id] ?? selectedSession
    }
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: session.timeZoneID) ?? workspace.calendar.timeZone
        return calendar
    }
    @State private var taskName: String
    @State private var startTime: String
    @State private var endTime: String
    @State private var error: String?
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    init(workspace: WorkspaceModel, selectedSession: RecordedSession) {
        self.workspace = workspace
        self.selectedSession = selectedSession
        _taskName = State(initialValue: selectedSession.task)
        _startTime = State(initialValue: selectedSession.startTime)
        _endTime = State(initialValue: selectedSession.editableEndTime)
    }

    private var editedStart: Date? { session.date(for: startTime, isEnd: false) }
    private var editedEnd: Date? { session.date(for: endTime, isEnd: true) }
    private var hasChanges: Bool { taskName != selectedSession.task || startTime != selectedSession.startTime || endTime != selectedSession.editableEndTime }
    private var validTaskName: Bool { taskName.trimmingCharacters(in: .whitespacesAndNewlines).count <= 200 }

    var body: some View {
        let accent = session.project.labelColor(in: environment)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Edit entry").font(.system(size: 24, weight: .semibold))
                Spacer()
                Label(session.source.title, systemImage: "clock").foregroundStyle(KeepTheme.Focus.secondary)
            }
            VStack(spacing: 8) {
                Label(session.project.name, systemImage: "folder").lineLimit(1)
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(accent)
                TextField("Unnamed task", text: $taskName).textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .semibold)).multilineTextAlignment(.center)
                    .accessibilityLabel("Session task name").onSubmit(save)
                    .help("Changes this entry only. Leave blank for an unnamed task.")
                if !validTaskName { Text("Use 200 characters or fewer.").foregroundStyle(KeepTheme.danger) }
            }.frame(maxWidth: .infinity)
            Divider()
            HStack {
                Image(systemName: "calendar").foregroundStyle(accent)
                Text(session.start, format: Date.FormatStyle(date: .complete, time: .omitted, calendar: calendar, timeZone: calendar.timeZone))
                Spacer()
            }.padding(.horizontal, 12).frame(height: 36).background { GlassControlSurface() }
            EntryTimeFields(context: session, accent: accent, start: $startTime, end: $endTime,
                            invalidDuration: $invalidDuration, submit: save)
            Divider()
            if let error { Text(error).font(.system(size: 12)).foregroundStyle(KeepTheme.danger).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Button(role: .destructive) { confirmingDelete = true } label: {
                    Text("Delete…").foregroundStyle(KeepTheme.danger)
                }
                    .buttonStyle(WorkspaceGlassButton()).disabled(!workspace.canTrack)
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(WorkspaceGlassButton()).keyboardShortcut(.cancelAction)
                Button(hasChanges ? "Save" : "Done") { save() }
                    .buttonStyle(WorkspaceGlassButton(primary: true, primaryColor: accent)).keyboardShortcut(.defaultAction)
                    .disabled(!workspace.canTrack || !validTaskName || invalidDuration)
            }
        }
        .padding(26).frame(width: 500).tint(accent).workspacePresentation()
        .environment(\.calendar, calendar).environment(\.timeZone, calendar.timeZone)
        .sheet(isPresented: $confirmingDelete, onDismiss: {
            if workspace.readIndex.sessions[selectedSession.id] == nil { dismiss() }
        }) {
            SessionDeletionDialog(session: session, canDelete: workspace.canTrack && workspace.readIndex.sessions[session.id] != nil) {
                try workspace.deleteSession(id: session.id)
            }
        }
    }

    @Environment(\.self) private var environment
    @State private var invalidDuration = false

    private func save() {
        guard workspace.canTrack, validTaskName, !invalidDuration else { return }
        guard hasChanges else { dismiss(); return }
        guard let editedStart, let editedEnd else {
            error = "Enter valid times as HH:mm or HH:mm:ss for this day."
            return
        }
        do {
            try workspace.editSession(id: session.id,
                start: startTime != selectedSession.startTime ? editedStart : nil,
                end: endTime != selectedSession.editableEndTime ? editedEnd : nil,
                task: taskName != selectedSession.task ? taskName : nil)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

#Preview {
    let workspace = TimesheetPreviewData.workspace()
    let week = TimesheetWeek(containing: .now)
    DashboardCalendarView(week: week, workspace: workspace, projection: WeeklyProjection(days: week.dayIDs, index: workspace.readIndex), hourHeight: 72)
        .padding(24).frame(width: 1100, height: 780).background(KeepTheme.paper)
}
