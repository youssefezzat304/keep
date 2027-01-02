import SwiftUI

struct WorkspacePagePicker<Page: Hashable>: View {
    @Environment(\.dashboardScale) private var scale
    let label: String
    let pages: [Page]
    let page: Page
    let title: (Page) -> String
    let symbol: (Page) -> String
    let select: (Page) -> Void
    var usesInk = false
    @Namespace private var selectionMotion

    private func pageButton(_ destination: Page) -> some View {
        let selected = page == destination
        return Button { select(destination) } label: {
            HStack(spacing: 7) {
                Image(systemName: symbol(destination))
                    .foregroundStyle(usesInk ? ButterInk.ink : selected ? KeepTheme.Focus.pine : KeepTheme.Focus.ink)
                Text(title(destination))
            }
            .font(.system(size: usesInk ? 16 * scale : 14, weight: usesInk ? .heavy : selected ? .semibold : .regular))
            .padding(.horizontal, 12 * scale).frame(height: usesInk ? 42 * scale : 32)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: usesInk ? 0 : 7).fill(usesInk ? ButterInk.lavender : KeepTheme.Focus.canvas)
                        .matchedGeometryEffect(id: "page", in: selectionMotion)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(keys: [.space, .return]) { _ in
            select(destination)
            return .handled
        }
        .accessibilityLabel("\(label) \(title(destination))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    var body: some View {
        HStack(spacing: usesInk ? 0 : 4) {
            ForEach(pages, id: \.self) { destination in
                if usesInk && destination != pages.first { ButterInk.ink.frame(width: 1.5, height: 42 * scale) }
                pageButton(destination)
            }
        }
        .padding(usesInk ? 0 : 4)
        .background(usesInk ? ButterInk.paper : KeepTheme.Focus.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            if usesInk { RoundedRectangle(cornerRadius: 10).strokeBorder(ButterInk.ink, lineWidth: 2).allowsHitTesting(false) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(label) view")
        .keepMotion(KeepMotion.selection, value: page)
    }
}
