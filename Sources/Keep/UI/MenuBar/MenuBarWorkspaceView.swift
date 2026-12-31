import AppKit
import SwiftUI

struct MenuBarWorkspaceView: View {
    static let panelSize = CGSize(width: 380, height: 680)
    let workspace: WorkspaceModel
    let tasks: DailyTaskStore
    let preferences: AppPreferences
    var height = Self.panelSize.height
    var onOpen: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selecting = false
    @State private var dismissRequest = 0
    @State private var editor = FocusTaskEditor()
    @State private var showsIssues = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            ActiveTargetHeader(editor: editor, workspace: workspace, isCompact: true,
                               presentation: .menuBar, dismissRequest: dismissRequest,
                               onExpansion: { selecting = $0 })
                .disabled(!workspace.canTrack)
                .layoutPriority(1)
            if preferences.showPomodoroTimer || preferences.showFlowTimer {
                TimerControlsCard(workspace: workspace, beforeAction: {
                    if editor.commit(to: workspace) { dismissRequest += 1 }
                }, preferences: preferences, inMenu: true)
                .fixedSize(horizontal: false, vertical: true)
            }
            if !preferences.showPomodoroTimer { StopPomodoroSoundButton(workspace: workspace) }
            if !selecting {
                Divider()
                todayTasks.frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: selecting)
        .padding(16)
        .frame(width: Self.panelSize.width, height: height, alignment: .topLeading)
        .foregroundStyle(KeepTheme.Focus.ink).tint(KeepTheme.Focus.pine)
        .keepAppearance(preferences.appearance)
        .onDisappear { editor.cancel(); dismissRequest += 1 }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "leaf.fill").font(.system(size: 23)).foregroundStyle(KeepTheme.Focus.pine)
            Text("keep").font(.system(size: 25, weight: .bold))
            Spacer()
            if hasIssues {
                Button { showsIssues = true } label: { Image(systemName: "exclamationmark.circle").frame(width: 12) }
                    .buttonStyle(KeepButtonStyle(emphasis: .quiet))
                    .accessibilityLabel("Show issues").help("Show issues and recovery actions")
                    .popover(isPresented: $showsIssues) { issues }
            }
            Button("Open Keep", action: onOpen).buttonStyle(WorkspaceGlassButton())
            Button { NSApplication.shared.terminate(nil) } label: {
                Image(systemName: "power").font(.system(size: 17)).frame(width: 36, height: 36)
                    .background { WorkspaceGlass(radius: 18) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quit Keep").help("Quit Keep")
        }
    }

    private var todayTasks: some View {
        let day = TaskDay.id(for: workspace.today, calendar: tasks.calendar)
        let rows = tasks.tasks(on: day)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Today’s tasks").font(.system(size: 18, weight: .bold))
                Spacer()
                Text("\(rows.filter { !$0.isComplete }.count) left").font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
            }
            KeepScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if rows.isEmpty && !tasks.loadFailed {
                        Text("No tasks planned for today.").foregroundStyle(KeepTheme.Focus.secondary).padding(14)
                    }
                    ForEach(rows, id: \.listID) { task in
                        if task.listID != rows.first?.listID { Divider().padding(.horizontal, 12) }
                        taskRow(task, day: day)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .background { WorkspaceGlass(radius: 15, tintOpacity: 0.14) }
            .accessibilityLabel("Today’s tasks")
        }
    }

    private func taskRow(_ task: FocusTask, day: String) -> some View {
        let reference: TaskReference = task.habitID.map { .habit(id: $0) } ?? .task(id: task.id, dayID: day)
        let active = workspace.taskReference == reference
        let flow = preferences.showFlowTimer && (!preferences.showPomodoroTimer || preferences.menuBarTimer == .flow)
        return HStack(spacing: 10) {
            Button {
                toggleCompletion(for: task, on: day)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: task.isComplete ? "checkmark.circle.fill" : "circle")
                        .keepSymbol()
                        .keepMotion(KeepMotion.selection, value: task.isComplete)
                        .font(.system(size: 19))
                        .foregroundStyle(task.isComplete ? KeepTheme.Focus.pine : KeepTheme.Focus.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title).font(.system(size: 15)).strikethrough(task.isComplete)
                    .keepMotion(KeepMotion.selection, value: task.isComplete)
                            .fixedSize(horizontal: false, vertical: true)
                        if task.habitID != nil { Text("Habit").font(.caption).foregroundStyle(KeepTheme.Focus.secondary) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .accessibilityLabel(task.habitID == nil ? task.title : "Habit: \(task.title)")
            .accessibilityValue(task.isComplete ? "Completed" : "Incomplete")
            .disabled(!tasks.canComplete(task, on: day, today: workspace.today))
            if !task.isComplete && (preferences.showFlowTimer || preferences.showPomodoroTimer) {
                Button {
                    workspace.startTask(task, on: day, timers: flow ? .flow : .focus)
                } label: {
                    Image(systemName: "play.fill").foregroundStyle(KeepTheme.Focus.pine).frame(width: 28, height: 28)
                }
                .accessibilityLabel("Start \(flow ? "Flow" : "Pomodoro") for \(task.title)")
                .help(flow ? "Start Flow" : "Start Pomodoro")
                .disabled(!workspace.canTrack)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 42)
        .background(active ? KeepTheme.Focus.selection : .clear)
    }

    private var hasIssues: Bool {
        if workspace.persistenceError != nil || tasks.persistenceError != nil || tasks.habitPersistenceError != nil { return true }
        return false
    }

    private var issues: some View {
        KeepSlimScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let error = workspace.persistenceError {
                    errorMessage(error) { workspace.retryPersistence() }
                }
                if let error = tasks.persistenceError ?? tasks.habitPersistenceError {
                    errorMessage(error) { tasks.retryPersistence() }
                }
            }.padding(20)
        }
        .frame(width: 320, height: 260)
        .background(KeepTheme.Focus.canvas).foregroundStyle(KeepTheme.Focus.ink)
        .keepAppearance(preferences.appearance)
    }

    private func errorMessage(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(message).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
            Button("Retry", action: retry).buttonStyle(KeepButtonStyle(emphasis: .quiet))
        }
    }

    private func toggleCompletion(for task: FocusTask, on day: String) {
        let today = Date.now
        guard day == TaskDay.id(for: today, calendar: tasks.calendar),
              let current = tasks.tasks(on: day).first(where: { $0.listID == task.listID }),
              tasks.canComplete(current, on: day, today: today) else { return }
        tasks.setComplete(!current.isComplete, taskID: current.id, on: day, habitID: current.habitID, today: today)
    }
}
