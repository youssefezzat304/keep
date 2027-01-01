import Foundation
import Observation

/// Window-local editing state; timer actions commit once before settling/starting time.
@Observable
final class FocusTaskEditor {
    var text = ""
    var nameExtension = "" {
        didSet { errorMessage = nil }
    }
    private(set) var focusRequest = 0
    private(set) var isEditing = false
    private(set) var habit: Habit?
    private(set) var errorMessage: String?
    private var initialText = ""

    var editsHabitExtension: Bool { habit != nil && text == initialText }
    var extendedTitle: String { HabitTaskName.title(habit?.name ?? "", extension: nameExtension) }
    var canCommit: Bool { !editsHabitExtension || extendedTitle.count <= 200 }

    func begin(in workspace: WorkspaceModel) {
        text = workspace.activeTaskName
        initialText = text
        habit = workspace.activeHabit
        nameExtension = workspace.habitNameExtension ?? ""
        errorMessage = nil
        isEditing = true
    }

    @discardableResult
    func commit(to workspace: WorkspaceModel) -> Bool {
        guard isEditing else { return true }
        guard canCommit else { return reject(HabitTaskNameError.tooLong) }
        if editsHabitExtension, let habit {
            guard workspace.activeHabit?.id == habit.id, workspace.activeHabit?.name == habit.name,
                  workspace.activeTaskName == initialText else { return reject(HabitTaskNameError.changedHabit) }
            do { try workspace.setHabitNameExtension(nameExtension, habitID: habit.id) }
            catch { return reject(error) }
        } else {
            workspace.setTaskName(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        isEditing = false
        return true
    }

    private func reject(_ error: Error) -> Bool {
        errorMessage = error.localizedDescription
        focusRequest += 1
        return false
    }

    func start(_ timers: WorkspaceModel.TaskTimers, in workspace: WorkspaceModel) {
        guard commit(to: workspace) else { return }
        switch timers {
        case .focus: workspace.play(.pomodoro)
        case .flow: workspace.play(.flow)
        case .both: workspace.startBothTimers()
        }
    }

    func cancel() { isEditing = false }
}
