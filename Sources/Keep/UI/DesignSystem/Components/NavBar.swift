import SwiftUI

struct NavBar: View {
    @Namespace private var selectionMotion
    let selection: WorkspaceTab
    let onSelectFocus: () -> Void
    let onSelectDashboard: () -> Void
    let onSelectHabits: () -> Void
    let onSelectStats: () -> Void
    var isCompact = false
    let onSelectSettings: () -> Void
    @FocusState private var focusedTab: String?

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(KeepTheme.Focus.pine)
                Text("keep")
                    .font(.system(size: 20, weight: .semibold))
            }
            .accessibilityElement(children: .combine)
            .frame(width: 86)

            Spacer(minLength: 12)

            tab("Focus", isSelected: selection == .focus, action: onSelectFocus)
            tab("Dashboard", isSelected: selection == .dashboard, action: onSelectDashboard)
            tab("Habits", isSelected: selection == .habits, action: onSelectHabits)
            tab("Stats", isSelected: selection == .stats, action: onSelectStats)
            Spacer(minLength: 12)
            tab("Settings", isSelected: selection == .settings, action: onSelectSettings)
                .frame(width: 86, alignment: .trailing)
        }
        .foregroundStyle(KeepTheme.Focus.ink)
        .padding(.horizontal, 16)
        .keepMotion(KeepMotion.navigation, value: selection)
        .overlay(alignment: .bottom) { Divider() }
    }

    @ViewBuilder private func navigationLabel(_ title: String) -> some View {
        if title == "Settings" { Image(systemName: "gearshape").font(.system(size: 16)) }
        else { Text(title).fixedSize() }
    }

    private func tab(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            navigationLabel(title)
                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                .padding(.horizontal, isCompact ? 6 : 12)
                .frame(height: 44)
                .overlay(alignment: .bottom) {
                    if isSelected && selection != .settings { KeepTheme.Focus.pine.frame(height: 3).matchedGeometryEffect(id: "underline", in: selectionMotion) }
                }
                .background {
                    if isSelected && selection == .settings {
                        RoundedRectangle(cornerRadius: 9).fill(KeepTheme.Focus.pine.opacity(0.12)).frame(height: 34)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .focused($focusedTab, equals: title)
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(focusedTab == title ? KeepTheme.focusRing : .clear, lineWidth: 2)
        }
        .accessibilityLabel(title)
        .help(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

}

#Preview {
    NavBar(selection: .dashboard, onSelectFocus: {}, onSelectDashboard: {}, onSelectHabits: {}, onSelectStats: {}, onSelectSettings: {})
        .padding().background(KeepTheme.paper)
}
