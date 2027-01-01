import SwiftUI

struct WorkspacePagePicker<Page: Hashable>: View {
    let label: String
    let pages: [Page]
    let page: Page
    let title: (Page) -> String
    let symbol: (Page) -> String
    let select: (Page) -> Void
    @Namespace private var selectionMotion

    private func pageButton(_ destination: Page) -> some View {
        let selected = page == destination
        return Button { select(destination) } label: {
            HStack(spacing: 7) {
                Image(systemName: symbol(destination))
                    .foregroundStyle(selected ? KeepTheme.Focus.pine : KeepTheme.Focus.ink)
                Text(title(destination))
            }
            .font(.system(size: 14, weight: selected ? .semibold : .regular))
            .padding(.horizontal, 12).frame(height: 32)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 7).fill(KeepTheme.Focus.canvas)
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
        HStack(spacing: 4) {
            ForEach(pages, id: \.self) { destination in
                pageButton(destination)
            }
        }
        .padding(4)
        .background(KeepTheme.Focus.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(label) view")
        .keepMotion(KeepMotion.selection, value: page)
    }
}
