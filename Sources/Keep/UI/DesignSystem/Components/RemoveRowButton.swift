import SwiftUI

struct RemoveRowButton: View {
    let label: String
    var subtle = false
    let action: () -> Void
    @State private var hovered = false
    @FocusState private var focused: Bool

    private var ink: Color {
        if subtle { return KeepTheme.Focus.secondary }
        return hovered ? KeepTheme.danger : KeepTheme.mutedInk
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ink)
                .frame(width: 28, height: 28)
                .background(subtle ? KeepTheme.Focus.selection.opacity(hovered ? 1 : 0) : KeepTheme.mutedWarm.opacity(hovered ? 0.7 : 0.3), in: RoundedRectangle(cornerRadius: 7))
                .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .focused($focused)
        .overlay {
            RoundedRectangle(cornerRadius: 7).strokeBorder(focused ? KeepTheme.focusRing : .clear, lineWidth: 2)
        }
        .accessibilityLabel(label)
        .help(label)
    }
}

struct DashboardRowMenu: View {
    let action: String
    let project: FocusProject
    var removesProject = false
    let onSelect: () -> Void

    var body: some View {
        let description = "\(action) \(project.name)"
        Menu {
            Button(action, role: .destructive, action: onSelect)
                .accessibilityLabel(description)
                .help(description)
        } label: {
            // AppKit takes the menu button's accessible title from its image.
            Image(systemName: removesProject ? "trash" : "xmark")
                .foregroundStyle(removesProject ? KeepTheme.danger : ButterInk.ink)
                .accessibilityLabel("Actions for \(project.name). \(action)")
                .font(.system(size: 16))
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(description)
    }
}
