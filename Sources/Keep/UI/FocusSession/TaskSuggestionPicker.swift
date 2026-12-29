import SwiftUI

struct TaskSuggestionPicker: View {
    @Bindable var editor: FocusTaskEditor
    let workspace: WorkspaceModel
    let onSubmit: () -> Void
    let onSelect: (TaskActivity) -> Void
    let onCancel: () -> Void
    @Environment(\.self) private var environment

    private var matches: [TaskActivity] {
        let query = editor.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return workspace.taskSuggestions.filter {
            query.isEmpty || editor.text == workspace.activeTaskName || $0.title.localizedStandardContains(query) || $0.project.name.localizedStandardContains(query)
        }
    }

    var body: some View {
        let results = matches
        let listHeight = 120 + CGFloat(workspace.taskSuggestions.count) * 44
        let pinned = results.filter(\.isPinned)
        let suggestions = pinned + results.filter { !$0.isPinned }
        InlineSelector(prompt: "What are you working on?", text: $editor.text, count: suggestions.count,
                       height: editor.habit == nil ? min(300, listHeight) : 300,
                       focusSearch: !editor.editsHabitExtension, submit: { index in
                           if let index { onSelect(suggestions[index]) } else { onSubmit() }
                       }, cancel: onCancel) { highlight in
            if editor.editsHabitExtension {
                HabitTaskExtensionField(editor: editor, onSubmit: onSubmit).disabled(!workspace.canTrack)
                Divider()
            }
            if suggestions.isEmpty {
                Text(workspace.taskSuggestions.isEmpty ? "Tasks you use with a timer will appear here." : "No matching tasks. Press Return to use this name.")
                    .foregroundStyle(KeepTheme.Focus.secondary).padding(8)
            }
            ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, activity in
                if index == 0 || index == pinned.count {
                    if index > 0 { Divider().padding(.vertical, 4) }
                    Text(activity.isPinned ? "Pinned" : "Recent")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KeepTheme.Focus.secondary).padding(.horizontal, 8)
                }
                row(activity)
                    .background(index == highlight ? KeepTheme.Focus.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .id(index)
            }
        }
    }

    private func referenceLabel(_ reference: TaskReference) -> String {
        switch reference { case .task(_, let day): "Task · \(day)"; case .habit: "Habit" }
    }

    private func row(_ activity: TaskActivity) -> some View {
        HStack(spacing: 8) {
            Button { onSelect(activity) } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(activity.title).font(.system(size: 14)).lineLimit(2)
                        if let reference = activity.taskReference {
                            Text(referenceLabel(reference)).font(.system(size: 10)).foregroundStyle(KeepTheme.Focus.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Label(activity.project.name, systemImage: "folder")
                        .font(.system(size: 12)).foregroundStyle(activity.project.labelColor(in: environment)).lineLimit(1)
                }
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                .padding(.horizontal, 8).contentShape(Rectangle())
            }
            .buttonStyle(SuggestionRowStyle())
            .accessibilityLabel("Select task \(activity.title), project \(activity.project.name)")
            Button { workspace.toggleTaskPin(activity) } label: {
                Image(systemName: activity.isPinned ? "pin.fill" : "pin").font(.system(size: 12))
                    .foregroundStyle(activity.isPinned ? KeepTheme.Focus.pine : KeepTheme.Focus.secondary)
            }
            .buttonStyle(KeepButtonStyle(emphasis: .plain))
            .help(activity.isPinned ? "Unpin task" : "Pin task")
            .accessibilityLabel("\(activity.isPinned ? "Unpin" : "Pin") task \(activity.title), project \(activity.project.name)")
            .disabled(!workspace.canTrack)
        }
    }
}

struct SuggestionRowStyle: ButtonStyle {
    @State private var hovered = false
    @Environment(\.isFocused) private var focused
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(hovered || configuration.isPressed ? KeepTheme.Focus.selection.opacity(0.45) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(focused ? KeepTheme.Focus.pine : .clear, lineWidth: 2).allowsHitTesting(false) }
            .onHover { hovered = $0 }
    }
}

extension EnvironmentValues {
    @Entry var fillsSelectorSpace = false
}

struct InlineSelector<Rows: View>: View {
    @Environment(\.fillsSelectorSpace) private var fillsSpace
    let prompt: String
    @Binding var text: String
    let count: Int
    var height: CGFloat = 300
    var focusSearch = true
    let submit: (Int?) -> Void
    let cancel: () -> Void
    @ViewBuilder let rows: (Int?) -> Rows
    @FocusState private var focused: Bool
    @State private var highlight: Int?

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(KeepTheme.Focus.secondary)
                TextField(prompt, text: $text)
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .onSubmit { submit(highlight.flatMap { $0 < count ? $0 : nil }) }
                    .onKeyPress(.downArrow) { move(1) }
                    .onKeyPress(.upArrow) { move(-1) }
                Button("Esc", action: cancel)
                    .buttonStyle(.plain).font(.caption)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(KeepTheme.Focus.ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                    .accessibilityLabel("Cancel search")
            }
            .padding(.leading, 12).padding(.trailing, 7).frame(height: 34)
            .background(KeepTheme.Focus.ink.opacity(focused ? 0.09 : 0.05), in: Capsule())
            ScrollViewReader { reader in
                KeepScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        Color.clear.frame(height: 0).id(-1)
                        rows(highlight)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: highlight) { _, value in
                    if let value { reader.scrollTo(value) }
                }
                .onChange(of: text) {
                    highlight = nil
                    reader.scrollTo(-1, anchor: .top)
                }
            }
        }
        .font(.system(size: 14))
        .padding(12)
        .frame(maxHeight: fillsSpace ? .infinity : height)
        .background { WorkspaceGlass(emphasized: true) }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .onAppear { focused = focusSearch }
        .onExitCommand(perform: cancel)
    }

    private func move(_ step: Int) -> KeyPress.Result {
        guard count > 0 else { return .ignored }
        highlight = min(count - 1, max(0, (highlight ?? (step > 0 ? -1 : count)) + step))
        return .handled
    }
}
