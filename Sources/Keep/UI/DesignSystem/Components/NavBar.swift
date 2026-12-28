import SwiftUI

struct NavBar: View {
    let selection: WorkspaceTab
    let onSelectFocus: () -> Void
    let onSelectDashboard: () -> Void
    let onSelectHabits: () -> Void
    let onSelectStats: () -> Void
    var isCompact = false
    let onSelectSettings: () -> Void
    var onEnterZen: (() -> Void)?
    @FocusState private var focusedTab: String?

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(selection.usesLandscape ? KeepTheme.Focus.pine : KeepTheme.accentStrong)
                Text("keep")
                    .font(.system(size: selection.usesLandscape ? 20 : 28, weight: .semibold))
            }
            .accessibilityElement(children: .combine)
            .frame(width: selection.usesLandscape ? 86 : nil)

            Spacer(minLength: 12)

            tab("Focus", symbol: "sun.max", isSelected: selection == .focus, action: onSelectFocus)
            tab("Dashboard", symbol: "square.grid.2x2", isSelected: selection == .dashboard, action: onSelectDashboard)
            tab(selection.usesLandscape ? "Habits" : "Habit tracker", symbol: "repeat", isSelected: selection == .habits, action: onSelectHabits)
            tab("Stats", symbol: "chart.bar", isSelected: selection == .stats, action: onSelectStats)
            if selection.usesLandscape { Spacer(minLength: 12) }
            tab("Settings", symbol: "slider.horizontal.3", isSelected: selection == .settings, action: onSelectSettings)
            if selection.usesLandscape, let onEnterZen {
                Button(action: onEnterZen) {
                    Image(systemName: "arrow.up.right.and.arrow.down.left").frame(width: 36, height: 36)
                }
                .buttonStyle(.plain).help("Enter Zen mode").accessibilityLabel("Enter Zen mode")
            }
        }
        .foregroundStyle(selection.usesLandscape ? KeepTheme.Focus.ink : KeepTheme.ink)
        .padding(.horizontal, selection.usesLandscape ? 16 : 0)
        .overlay(alignment: .bottom) { if selection.usesLandscape { Divider() } }
    }

    @ViewBuilder private func navigationLabel(_ title: String, symbol: String) -> some View {
        if selection.usesLandscape {
            if title == "Settings" { Image(systemName: "gearshape").font(.system(size: 16)) }
            else { Text(title).fixedSize() }
        } else if isCompact { Image(systemName: symbol).font(.system(size: 16)).frame(width: 18) }
        else { Label(title, systemImage: symbol).fixedSize() }
    }

    private func tab(_ title: String, symbol: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            navigationLabel(title, symbol: symbol)
                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                .padding(.horizontal, selection.usesLandscape ? (isCompact ? 6 : 12) : isCompact ? 12 : 14)
                .frame(height: selection.usesLandscape ? 44 : 36)
                .overlay(alignment: .bottom) { if isSelected && selection.usesLandscape { KeepTheme.Focus.pine.frame(height: 3) } }
                .background(isSelected && !selection.usesLandscape ? KeepTheme.mutedWarm.mix(with: KeepTheme.highlight, by: 0.55) : .clear,
                            in: RoundedRectangle(cornerRadius: 10))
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
