import AppKit
import SwiftUI

@main enum DashboardCorrectionsChecks {
    static var checks = 0, renders = 0
    static func expect(_ value: Bool, _ message: String) { checks += 1; precondition(value, message) }
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.001 }
    static func main() {
        let app = NSApplication.shared, runner = CorrectionsRunner()
        app.delegate = runner; app.setActivationPolicy(.accessory); app.run()
        withExtendedLifetime(runner) {}
    }
    static func run() async throws {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt; calendar.firstWeekday = 2
        let day = "2026-10-15"
        guard let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 15, hour: 16)),
              let defaults = UserDefaults(suiteName: "keep.dashboard-corrections.\(UUID().uuidString)") else { throw CocoaError(.coderInvalidValue) }
        let clock = ContinuousClock.now, project = FocusProject.defaults[0]
        func date(_ hour: Int, _ minute: Int = 0, day: Int = 15) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour, minute: minute)) ?? .distantPast
        }
        checkClearing(calendar: calendar, now: now, clock: clock)
        let persistence = TimesheetPersistence(defaults: defaults)
        defer { defaults.removeObject(forKey: persistence.key) }
        var ledger = TimesheetLedger()
        ledger.record(project: project, from: date(0, day: 14), seconds: 19 * 3600, calendar: calendar, sessionID: UUID(), task: "Accidental long timer")
        ledger.record(project: .defaults[1], from: date(10), seconds: 3600, calendar: calendar, sessionID: UUID(), task: "German")
        ledger.record(project: project, from: date(9, day: 16), seconds: 3600, calendar: calendar, sessionID: UUID())
        try persistence.save(ledger)
        let workspace = WorkspaceModel(persistence: persistence, calendar: calendar, date: now)
        defer { workspace.shutdown() }
        let cache = StatsCache(), supplement = StatsSupplement(taskRevision: 0, habitRevision: 0, tasks: [], habits: [])
        var cursor: (epoch: UUID, revision: UInt64)?
        func check(_ expected: Double, at instant: ContinuousClock.Instant = clock, date: Date = now) async throws {
            let projectSeconds = workspace.weeklyProjectSeconds(projectID: project.id, today: date)
            let week = TimesheetWeek(containing: date, calendar: calendar)
            let days = week.days.filter { $0.date <= date }.map(\.id)
            expect(near(projectSeconds, expected), "Project goal follows corrected Timesheet totals")
            expect(near(projectSeconds, workspace.ledger.entries.filter { $0.project.id == project.id && days.contains($0.dayID) }.reduce(0) { $0 + $1.seconds }), "Goal and visible Timesheet share the same current-week time")
            let batch = workspace.readIndex.batch(since: cursor?.revision, epoch: cursor?.epoch)
            var query = StatsQuery(); query.anchor = calendar.date(byAdding: .weekOfYear, value: -2, to: date); query.projectID = "missing"
            let stats = try await cache.snapshot(batch: batch, query: query, supplement: supplement, now: date, calendar: calendar)
            expect(near(stats.weeklyGoalSeconds, expected + 3600), "Cached weekly goal follows all projects' corrected totals independently of date/project filters")
            cursor = (batch.epoch, batch.revision)
        }
        let week = TimesheetWeek(containing: now, calendar: calendar)
        let other = FocusProject.defaults[1]
        var hours = TimesheetLedger()
        for item in [project, other] {
            hours.record(project: item, from: date(item == project ? 8 : 10), seconds: 3600, calendar: calendar, sessionID: UUID())
        }
        let rows = WorkspaceModel(ledger: hours, calendar: calendar, date: now)
        defer { rows.shutdown() }
        for item in [project, other] {
            rows.removeTimesheetProject(item, dayIDs: week.dayIDs, at: clock, date: now)
        }
        let rowCache = StatsCache()
        var rowCursor: (epoch: UUID, revision: UInt64)?
        for (step, expected) in [0.0, 3600, 7200, 7200].enumerated() {
            if step > 0 { rows.undoTimesheetRemoval(at: clock, date: now) }
            let projection = WeeklyProjection(days: week.dayIDs, index: rows.readIndex)
            expect(rows.ledger.total(dayIDs: week.dayIDs) == expected && projection.total == expected &&
                   projection.sessionTotal == expected, "Undo should restore \(expected) seconds in the ledger and index")
            if step == 1 { expect(projection.projects == [other], "Restore the last project first") }
            let batch = rows.readIndex.batch(since: rowCursor?.revision, epoch: rowCursor?.epoch)
            let stats = try await rowCache.snapshot(batch: batch, query: StatsQuery(), supplement: supplement, now: now, calendar: calendar)
            expect(stats.weeklyGoalSeconds == expected, "Stats follows each undo and the empty stack")
            rowCursor = (batch.epoch, batch.revision)
        }
        let previous = TimesheetWeek(containing: date(9, day: 8), calendar: calendar)
        rows.edit(seconds: 900, project: project, dayID: "2026-10-08", at: clock, date: now)
        rows.edit(seconds: 3300, project: project, dayID: day, at: clock, date: now)
        rows.selectProject(project, at: clock, date: now)
        rows.play(.flow, at: clock, date: now)
        rows.removeTimesheetProject(project, dayIDs: week.dayIDs, at: clock, date: now)
        rows.removeTimesheetProject(project, dayIDs: previous.dayIDs, at: clock, date: now)
        try rows.updateProject(project, name: "Renamed", accent: project.accent, hourlyRate: nil, at: clock, date: now)
        rows.undoTimesheetRemoval(at: clock + .seconds(10), date: now.addingTimeInterval(10))
        expect(rows.lastTimesheetRemoval?.dayIDs == week.dayIDs && rows.lastTimesheetRemoval?.project.name == "Renamed" &&
               rows.ledger.total(dayIDs: previous.dayIDs) == 900 && rows.ledger.seconds(projectID: project.id, dayID: day) == 10,
               "Undo isolates weeks and resolves the next project's current name")
        rows.undoTimesheetRemoval(at: clock + .seconds(20), date: now.addingTimeInterval(20))
        rows.stop(.flow, at: clock + .seconds(30), date: now.addingTimeInterval(30))
        let restoredSessions = rows.ledger.sessions.filter { $0.project.id == project.id }
        expect(rows.ledger.seconds(projectID: project.id, dayID: day) == 3330 &&
               restoredSessions.reduce(0) { $0 + $1.seconds } == 3630, "Keep manual correction and all new Flow time")
        expect(restoredSessions.allSatisfy { $0.project.name == "Renamed" } &&
               rows.ledger.entries.filter { $0.project.id == project.id }.allSatisfy { $0.project.name == "Renamed" },
               "Both weeks restore current metadata")

        try await check(19 * 3600)
        workspace.edit(seconds: 10 * 3600 + 22 * 60, project: project, dayID: "2026-10-14", at: clock, date: now)
        try await check(37320)
        expect(workspace.ledger.sessions.first?.seconds == 19 * 3600, "A total correction never silently rewrites recorded Calendar history")
        workspace.selectProject(project, at: clock, date: now); workspace.play(.flow, at: clock, date: now)
        workspace.synchronize(at: clock + .seconds(60), date: now.addingTimeInterval(60))
        try await check(37380, at: clock + .seconds(60), date: now.addingTimeInterval(60))
        workspace.edit(seconds: 0, project: project, dayID: day, at: clock + .seconds(60), date: now.addingTimeInterval(60))
        try await check(37320, at: clock + .seconds(60), date: now.addingTimeInterval(60))
        workspace.stopBothTimers(at: clock + .seconds(90), date: now.addingTimeInterval(90))
        try await check(37350, at: clock + .seconds(90), date: now.addingTimeInterval(90))
        if let accidental = workspace.ledger.sessions.first(where: { $0.task == "Accidental long timer" }) {
            try workspace.editSession(id: accidental.id, start: accidental.start, end: accidental.end.addingTimeInterval(-60), at: clock + .seconds(90), date: now.addingTimeInterval(90))
            try await check(37290)
            workspace.removeTimesheetProject(project, dayIDs: ["2026-10-14", day], at: clock + .seconds(90), date: now.addingTimeInterval(90))
            try await check(0)
            workspace.undoTimesheetRemoval(at: clock + .seconds(90), date: now.addingTimeInterval(90))
            try await check(37290)
        }
        let reloaded = WorkspaceModel(persistence: persistence, calendar: calendar, date: now)
        defer { reloaded.shutdown() }
        expect(near(reloaded.weeklyProjectSeconds(projectID: project.id, today: now), 37290), "Corrected goals survive reload and exclude future time")
        try workspace.updateProjectTargets(projectID: project.id, targets: .init(goal: 1200, minimum: 1020), at: clock + .seconds(90), date: now.addingTimeInterval(90))
        let snapshot = PersistentSnapshot(workspace: workspace.ledger, tasks: TaskArchive(), habits: HabitArchive(), settings: PortableSettings(SettingsArchive()), projects: workspace.readIndex.statsProjects, capturedAt: now, calendar: calendar)
        let reports = try ExportReports.make(.init(data: .stats, from: now, through: now, projectID: "missing", taskKeys: nil), snapshot: snapshot)
        let targetCSV = reports.first { $0.filename == "weekly_targets.csv" }.map { String(decoding: $0.contents, as: UTF8.self) } ?? ""
        expect(targetCSV.contains("37290.0"), "Project goal exports use the same corrected progress")

        func session(_ id: String, _ project: FocusProject, _ start: Int, _ end: Int, title: String = "Work") -> RecordedSession {
            let midnight = calendar.startOfDay(for: now)
            return .init(id: id, recordingID: UUID(), dayID: day, project: project, task: title, source: .flow, timeZoneID: calendar.timeZone.identifier,
                         start: midnight.addingTimeInterval(Double(start * 60)), end: midnight.addingTimeInterval(Double(end * 60)))
        }
        let a = session("a", project, 600, 620), b = session("b", project, 630, 660, title: "Review")
        let grouped = CalendarProjectBlock.grouping([b, a])
        expect(grouped.count == 1 && grouped[0].sessions.map(\.id) == ["a", "b"], "Consecutive same-project sessions share one block in chronological order")
        expect(grouped[0].gaps == [620..<630] && grouped[0].seconds == 3000, "The ten-minute gap is excluded from recorded focus time")
        expect(grouped[0].titles == ["Work", "Review"], "Grouping preserves different task titles")
        let touching = CalendarProjectBlock.grouping([a, session("touching", project, 620, 640)])
        expect(touching[0].gaps.isEmpty, "Touching entries form a continuous block")
        let overlapping = CalendarProjectBlock.grouping([a, session("overlap", project, 610, 640), session("contained", project, 612, 615)])
        expect(overlapping.count == 1 && overlapping[0].gaps.isEmpty && overlapping[0].endMinute == 640, "Overlapping and contained entries do not invent gaps")
        let intervening = CalendarProjectBlock.grouping([a, session("other", .defaults[1], 620, 630), b])
        expect(intervening.count == 3, "Another project interrupts a run instead of being shaded as a gap")
        let sameName = FocusProject(id: "different-id", name: project.name, accent: project.accent, category: project.category)
        expect(CalendarProjectBlock.grouping([a, session("different", sameName, 625, 640)]).count == 2, "Project identity, not name/color, controls grouping")
        expect(CalendarProjectBlock.placements(grouped, hourHeight: 48).count == 1, "Grouped sessions stay together")
        let separate = CalendarProjectBlock.grouping([session("short", project, 600, 605), session("different", .defaults[1], 606, 611)])
        let short = CalendarProjectBlock.placements(separate, hourHeight: 72)
        expect(short.map(\.top) == [722, 746] && short[0].visibleHeight == 24, "Short blocks expose selectable headers")
        let actualOverlap = CalendarProjectBlock.grouping([a, session("other-project", .defaults[1], 610, 650)])
        let stack = CalendarProjectBlock.placements(actualOverlap, hourHeight: 108)
        expect(stack[0].height > stack[0].visibleHeight && stack[1].top + stack[1].height == 1168, "Stacks keep their end time")
        let isolated = CalendarProjectBlock.grouping([a, session("later", .defaults[1], 800, 840)])
        expect(CalendarProjectBlock.placements(isolated, hourHeight: 72).map(\.top) == [722, 962], "Isolated blocks retain start positions")
        let late = CalendarProjectBlock.grouping([session("late", project, 1438, 1439), session("last", .defaults[1], 1439, 1440)])
        expect(CalendarProjectBlock.placements(late, hourHeight: 48).map(\.top) == [1098, 1122], "Late stacks remain selectable before midnight")
        print("Passed \(checks) corrected goal and calendar grouping checks")

        var visualLedger = TimesheetLedger()
        let visualDate = Date.now, visualStart = calendar.startOfDay(for: visualDate)
        for (start, minutes, project, title) in [
            (9 * 60, 20, FocusProject.defaults[0], "Work"), (9 * 60 + 30, 30, .defaults[0], "Review notes"),
            (11 * 60, 45, .defaults[1], "Listening"), (11 * 60 + 55, 35, .defaults[1], "Reading"),
            (13 * 60, 8, .defaults[0], "Short entry"), (13 * 60 + 10, 15, .defaults[1], "Different project"),
            (14 * 60, 30, .defaults[0], "Work")
        ] {
            visualLedger.record(project: project, from: visualStart.addingTimeInterval(Double(start * 60)), seconds: Double(minutes * 60), calendar: calendar, sessionID: UUID(), task: title)
        }
        let visual = WorkspaceModel(ledger: visualLedger, calendar: calendar, date: visualDate)
        defer { visual.shutdown() }
        let output = URL(fileURLWithPath: "/tmp/keep-dashboard-corrections-renders")
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        for appearance in [AppAppearance.light, .dark] {
            for (label, size) in [("default", NSSize(width: 1000, height: 900)), ("narrow", NSSize(width: 680, height: 650)), ("wide", NSSize(width: 1710, height: 1080))] {
                for page in DashboardPage.allCases {
                    let root = DashboardView(workspace: visual, initialPage: page).padding(24).background(KeepTheme.paper).keepAppearance(appearance)
                    try await render(root, size: size, to: output.appendingPathComponent("\(page.rawValue)-\(label)-\(appearance.rawValue).png"))
                }
            }
            let week = TimesheetWeek(containing: visualDate, calendar: calendar)
            guard let selectedDay = week.days.first(where: { calendar.isDate($0.date, inSameDayAs: visualDate) }) else {
                throw CocoaError(.coderInvalidValue)
            }
            let timeline = TimesheetDaySessions(workspace: visual, project: project, day: selectedDay)
            try await render(timeline.keepAppearance(appearance), size: NSSize(width: 500, height: 560),
                             to: output.appendingPathComponent("entries-\(appearance.rawValue).png"))
        }
        print("Rendered \(renders) native dashboard and grouped-entry layouts in \(output.path)")
        if ProcessInfo.processInfo.environment["KEEP_DASHBOARD_CORRECTIONS_INTERACTIVE"] == "1" {
            NSApp.setActivationPolicy(.regular)
            let window = NSWindow(contentRect: NSRect(x: 120, y: 100, width: 1000, height: 900), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false; window.title = "Keep — isolated dashboard corrections"
            let host = NSHostingView(rootView: DashboardView(workspace: visual, initialPage: .calendar).padding(24).background(KeepTheme.paper).keepAppearance(.light)); host.sizingOptions = []
            window.contentView = host; window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
            FileHandle.standardOutput.write(Data("Interactive dashboard corrections ready.\n".utf8))
            try await Task.sleep(for: .seconds(90)); window.close()
        }
    }

    static func checkClearing(calendar: Calendar, now: Date, clock: ContinuousClock.Instant) {
        let project = FocusProject.defaults[0], other = FocusProject.defaults[1]
        let days = TimesheetWeek(containing: now, calendar: calendar).dayIDs
        let previous = TimesheetWeek(containing: now.addingTimeInterval(-7 * 86400), calendar: calendar).dayIDs
        let day = TimesheetWeek.dayID(for: now, calendar: calendar)
        var ledger = TimesheetLedger()
        ledger.record(project: project, from: now.addingTimeInterval(-3600), seconds: 600, calendar: calendar, sessionID: UUID())
        ledger.setSeconds(0, project: project, dayID: day)
        ledger.setSeconds(300, project: other, dayID: day)
        ledger.setSeconds(900, project: project, dayID: previous[0])
        ledger.setSeconds(0, project: .unassigned, dayID: day)
        let model = WorkspaceModel(ledger: ledger, calendar: calendar, date: now)
        defer { model.shutdown(at: clock + .seconds(5), date: now.addingTimeInterval(5)) }
        func request(_ item: FocusProject, _ review: TimesheetRemoval? = nil, offset: Int = 0) -> TimesheetRemoval? {
            model.requestTimesheetClear(item, dayIDs: days, confirmed: review, at: clock + .seconds(offset), date: now.addingTimeInterval(Double(offset)))
        }
        expect(request(.unassigned) == nil && model.lastTimesheetRemoval?.isEmpty == true, "Direct removal is limited to empty rows")
        let history = model.lastTimesheetRemoval
        guard let recorded = request(project), let manual = request(other) else { preconditionFailure("Missing review") }
        expect(recorded.seconds == 0 && recorded.sessions.count == 1, "Zero adjusted time still requires session confirmation")
        expect(manual.seconds == 300 && manual.sessions.isEmpty, "Untimed adjustments require confirmation")
        _ = model.requestTimesheetClear(project, dayIDs: previous, confirmed: recorded, at: clock, date: now)
        _ = request(other, recorded)
        expect(model.lastTimesheetRemoval == history && model.ledger.sessions == ledger.sessions &&
               model.ledger.total(dayIDs: previous) == 900 && model.ledger.total(dayIDs: days) == 300,
               "Abandoning review or switching week or project preserves data and undo")
        model.edit(seconds: 450, project: other, dayID: day, at: clock, date: now)
        guard let revised = request(other, manual) else { preconditionFailure("Stale adjustment was cleared") }
        expect(revised.seconds == 450 && model.lastTimesheetRemoval == history, "Review changes from another window")
        _ = request(other, revised)
        expect(model.lastTimesheetRemoval == revised && model.ledger.sessions == ledger.sessions &&
               model.ledger.total(dayIDs: previous) == 900 && model.projects.contains(other), "Clear only the named row and retain the catalog")
        _ = request(project, recorded)
        expect(model.ledger.sessions.isEmpty && model.lastTimesheetRemoval == recorded, "Confirmation clears the reviewed sessions")
        model.undoTimesheetRemoval(at: clock, date: now)
        expect(model.lastTimesheetRemoval == revised && model.ledger.sessions == ledger.sessions, "The next undo is available immediately")
        model.selectProject(project, at: clock, date: now)
        model.play(.flow, at: clock, date: now)
        guard let live = request(project, offset: 1), let changed = request(project, live, offset: 5) else {
            preconditionFailure("Live time needs a fresh review")
        }
        expect(changed.seconds == 5 && changed.sessions.count == 2 && model.lastTimesheetRemoval == revised,
               "Settle live time before accepting a stale confirmation")
        _ = request(project, changed, offset: 5)
        expect(model.lastTimesheetRemoval == changed && model.isRecording(at: clock + .seconds(5)),
               "Confirming the updated row leaves the timer running")
    }

    static func render<V: View>(_ root: V, size: NSSize, to url: URL) async throws {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: root); host.sizingOptions = []
        window.contentView = host; host.frame = NSRect(origin: .zero, size: size); window.orderFront(nil)
        try await Task.sleep(for: .milliseconds(300)); host.layoutSubtreeIfNeeded()
        expect(abs(host.bounds.width - size.width) < 1 && abs(host.bounds.height - size.height) < 1, "Native dashboard retains its requested viewport")
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { throw CocoaError(.coderInvalidValue) }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.coderInvalidValue) }
        try png.write(to: url); window.close(); renders += 1
    }
}

private final class CorrectionsRunner: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            do { try await DashboardCorrectionsChecks.run() }
            catch { preconditionFailure("Dashboard corrections failed: \(error)") }
            NSApp.stop(nil)
            if let event = NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: 0, data1: 0, data2: 0) { NSApp.postEvent(event, atStart: true) }
        }
    }
}
