import SwiftUI

struct HabitTaskExtensionField: View {
    @Bindable var editor: FocusTaskEditor
    let onSubmit: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        if let habit = editor.habit {
            VStack(alignment: .leading, spacing: 8) {
                Text(habit.name).font(.system(size: 15, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Name extension (optional)").font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
                TextField("Name extension (optional)", text: $editor.nameExtension)
                    .modifier(KeepInputStyle(focus: $isFocused))
                    .accessibilityLabel("Habit name extension, optional")
                    .help("Add a detail, such as the book you’re reading")
                    .onSubmit(onSubmit)
                Text(editor.extendedTitle).font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Task name: \(editor.extendedTitle)")
                if !editor.canCommit || editor.errorMessage != nil {
                    Text(editor.errorMessage ?? HabitTaskNameError.tooLong.localizedDescription)
                        .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.pine)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button("Save extension", action: onSubmit)
                    .buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .disabled(!editor.canCommit)
            }
            .onAppear { isFocused = true }
            .onChange(of: editor.focusRequest) { isFocused = true }
        }
    }
}
