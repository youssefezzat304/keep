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

    private var usesInk: Bool { selection == .focus || selection == .dashboard }

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: usesInk ? "square.on.square" : "leaf.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(usesInk ? ButterInk.ink : KeepTheme.Focus.pine)
                Text("keep").fixedSize()
                    .font(.system(size: usesInk ? 24 : 20, weight: usesInk ? .black : .semibold))
            }
            .accessibilityElement(children: .combine)
            .frame(width: usesInk ? 102 : 86)

            Spacer(minLength: 12)

            tab("Focus", isSelected: selection == .focus, action: onSelectFocus)
            tab("Dashboard", isSelected: selection == .dashboard, action: onSelectDashboard)
            tab("Habits", isSelected: selection == .habits, action: onSelectHabits)
            tab("Stats", isSelected: selection == .stats, action: onSelectStats)
            Spacer(minLength: 12)
            tab("Settings", isSelected: selection == .settings, action: onSelectSettings)
                .frame(width: usesInk ? 102 : 86, alignment: .trailing)
        }
        .foregroundStyle(usesInk ? ButterInk.ink : KeepTheme.Focus.ink)
        .padding(.horizontal, 16)
        .keepMotion(KeepMotion.navigation, value: selection)
        .background(usesInk ? ButterInk.paper : .clear)
        .overlay(alignment: .bottom) {
            if usesInk { ButterInk.ink.frame(height: 2) } else { Divider() }
        }
    }

    @ViewBuilder private func navigationLabel(_ title: String) -> some View {
        if title == "Settings" { Image(systemName: "gearshape").font(.system(size: 16)) }
        else { Text(title).fixedSize() }
    }

    private func tab(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            navigationLabel(title)
                .font(.system(size: usesInk && !isCompact ? 17 : 13, weight: usesInk ? .heavy : isSelected ? .medium : .regular))
                .padding(.horizontal, isCompact ? 6 : 12)
                .frame(height: 44)
                .overlay(alignment: .bottom) {
                    if !usesInk && isSelected && selection != .settings { KeepTheme.Focus.pine.frame(height: 3).matchedGeometryEffect(id: "underline", in: selectionMotion) }
                }
                .background {
                    if usesInk && isSelected {
                        Color.clear.frame(height: 34).inkPanel(ButterInk.butter)
                    } else if isSelected && selection == .settings {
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
