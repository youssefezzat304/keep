import SwiftUI

struct CalendarEntryTaskPicker: View {
    @Binding var name: String
    let suggestions: [CalendarEntryTaskSuggestion]
    let onSelect: (CalendarEntryTaskSuggestion) -> Void
    let onUseName: () -> Void
    let onClose: () -> Void

    var body: some View {
        let matches = CalendarEntryTaskSuggestion.matching(name, in: suggestions)
        InlineSelector(prompt: "Search or name a task", text: $name, count: matches.count,
                       height: min(280, 130 + CGFloat(suggestions.count) * 48), submit: { index in
            if let index { onSelect(matches[index]) } else { onUseName() }
        }, cancel: onClose) { highlight in
            ForEach(Array(matches.enumerated()), id: \.element.id) { index, suggestion in
                Button { onSelect(suggestion) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(suggestion.title).lineLimit(2)
                        Text(suggestion.detail).font(.caption).foregroundStyle(KeepTheme.Focus.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 10).contentShape(Rectangle())
                }
                .buttonStyle(SuggestionRowStyle())
                .background(index == highlight ? KeepTheme.Focus.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
                .id(index)
            }
            Button(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Use unnamed task" : "Use entered name", action: onUseName)
                .buttonStyle(KeepButtonStyle(emphasis: .plain))
        }
        .frame(width: 360)
    }
}
