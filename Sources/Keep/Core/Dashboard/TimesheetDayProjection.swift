import Foundation

/// A project's chronological entries and any legacy correction without timestamps.
struct TimesheetDayProjection {
    enum TimelineItem: Equatable {
        case entry(Int, RecordedSession)
        case idle(TimeInterval)
        case project(FocusProject, TimeInterval)
    }

    let sessions: [RecordedSession]
    let total: Double
    private let day: [RecordedSession]
    var recorded: Double { sessions.reduce(0) { $0 + $1.seconds } }
    var adjustment: Double { total - recorded }
    var isEmpty: Bool { sessions.isEmpty && total == 0 }

    init(projectID: String, dayID: String, index: WorkspaceReadIndex) {
        _ = index.revision
        day = index.sessions(on: dayID)
        sessions = day.filter { $0.project.id == projectID }
        total = index.entries["\(projectID)/\(dayID)"]?.seconds ?? 0
    }

    var timeline: [TimelineItem] {
        guard let first = sessions.first else { return [] }
        var result: [TimelineItem] = [.entry(1, first)]
        var coveredUntil = first.end
        var index = day.startIndex
        for (offset, entry) in sessions.enumerated().dropFirst() {
            // Walk the day's sorted recordings once. Only uncovered time is idle.
            while coveredUntil < entry.start, index < day.endIndex, day[index].start < entry.start {
                let other = day[index]
                index += 1
                guard other.project.id != first.project.id, other.end > coveredUntil else { continue }
                if other.start > coveredUntil {
                    result.append(.idle(other.start.timeIntervalSince(coveredUntil)))
                }
                let end = min(other.end, entry.start)
                let seconds = end.timeIntervalSince(max(coveredUntil, other.start))
                if case .project(let previous, let duration) = result.last, previous.id == other.project.id {
                    result[result.count - 1] = .project(previous, duration + seconds)
                } else {
                    result.append(.project(other.project, seconds))
                }
                coveredUntil = end
                if other.end > entry.start { index -= 1; break }
            }
            if entry.start > coveredUntil {
                result.append(.idle(entry.start.timeIntervalSince(coveredUntil)))
            }
            result.append(.entry(offset + 1, entry))
            coveredUntil = max(coveredUntil, entry.end)
        }
        return result
    }
}
