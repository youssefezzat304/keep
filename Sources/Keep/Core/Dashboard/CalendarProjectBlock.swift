import Foundation

/// A visual run of one project's entries. Its gaps never become recorded time.
struct CalendarProjectBlock: Identifiable {
    let id: String
    let project: FocusProject
    var sessions: [RecordedSession]
    var startMinute: Double { sessions.map(\.startMinute).min() ?? 0 }
    var endMinute: Double { sessions.map(\.endMinute).max() ?? startMinute }
    var seconds: Double { sessions.reduce(0) { $0 + $1.seconds } }
    var startTime: String { sessions.first?.startTime ?? "" }
    var endTime: String { sessions.max { $0.endMinute < $1.endMinute }?.editableEndTime ?? "" }
    var titles: [String] {
        var seen: Set<String> = []
        return sessions.map(\.title).filter { seen.insert($0).inserted }
    }
    var gaps: [Range<Double>] {
        var end = startMinute, result: [Range<Double>] = []
        for session in sessions {
            if session.startMinute > end { result.append(end..<session.startMinute) }
            end = max(end, session.endMinute)
        }
        return result
    }

    static func grouping(_ sessions: [RecordedSession]) -> [CalendarProjectBlock] {
        let ordered = sessions.sorted {
            if $0.startMinute != $1.startMinute { return $0.startMinute < $1.startMinute }
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.id < $1.id
        }
        var blocks: [CalendarProjectBlock] = []
        for session in ordered {
            if let last = blocks.last, last.project.id == session.project.id,
               last.sessions.first?.dayID == session.dayID,
               last.sessions.first?.timeZoneID == session.timeZoneID {
                blocks[blocks.count - 1].sessions.append(session)
            } else {
                blocks.append(.init(id: session.id, project: session.project, sessions: [session]))
            }
        }
        return blocks
    }

    struct Placement: Identifiable {
        let block: CalendarProjectBlock
        let top: Double
        let height: Double
        let visibleHeight: Double
        var id: String { block.id }
    }

    static func placements(_ blocks: [CalendarProjectBlock], hourHeight: Double) -> [Placement] {
        // Reserve a selectable title strip, backing up late stacks at midnight.
        let strip = 24.0
        let bottom = max(24 * hourHeight, Double(blocks.count) * strip + 6)
        var tops: [Double] = []
        for (index, block) in blocks.enumerated() {
            let ideal = block.startMinute / 60 * hourHeight + 2
            let latest = bottom - 30 - Double(blocks.count - index - 1) * strip
            tops.append(min(latest, max(ideal, (tops.last ?? -strip) + strip)))
        }
        return blocks.enumerated().map { index, block in
            let top = tops[index]
            let next = index + 1 < tops.count ? tops[index + 1] : bottom
            let end = block.endMinute / 60 * hourHeight - 2
            let height = max(30, end - top)
            return Placement(block: block, top: top, height: height, visibleHeight: min(height, next - top))
        }
    }
}
