import SwiftUI

struct WorkspaceGlass: View {
    var radius: CGFloat = 20
    var emphasized = false
    var tintOpacity: Double = 0.57
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast


    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let solid = opaque || contrast == .increased
        let tint = KeepTheme.Focus.canvas
        ZStack {
            shape.fill(tint.opacity(solid ? 1 : emphasized ? 0.72 : tintOpacity))
            WorkspaceGlassBorder(shape: shape, solid: solid)
        }
        .shadow(color: .black.opacity(emphasized ? 0.13 : 0.06), radius: 5, y: 3)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct WorkspaceGlassBorder: View {
    let shape: RoundedRectangle
    let solid: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        shape.strokeBorder(solid ? KeepTheme.Focus.secondary : .white.opacity(scheme == .dark ? 0.24 : 0.82))
    }
}

struct WorkspaceGlassButton: ButtonStyle {
    var primary = false
    var primaryColor = KeepTheme.Focus.pine
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(primary ? KeepTheme.Focus.onPine : KeepTheme.Focus.ink)
            .padding(.horizontal, 12).frame(minHeight: 34)
            .background {
                if primary { RoundedRectangle(cornerRadius: 9).fill(primaryColor) }
                else { WorkspaceGlass(radius: 9, emphasized: hovered) }
            }
            .contentShape(Rectangle())
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
            .onHover { hovered = $0 }
            .keepMotion(KeepMotion.hover, value: hovered)
            .keepPress(configuration.isPressed)
    }
}

/// Let the presentation material cover the native popover arrow and sheet corners.
private struct WorkspacePresentation: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let solid = opaque || contrast == .increased
        content
            .foregroundStyle(KeepTheme.Focus.ink)
            .tint(KeepTheme.Focus.pine)
            .presentationBackground {
                if solid {
                    KeepTheme.Focus.canvas
                } else {
                    Rectangle().fill(.thinMaterial)
                        .overlay {
                            LinearGradient(colors: [KeepTheme.Focus.canvas.opacity(0.52),
                                                    KeepTheme.Focus.canvas.opacity(0.18)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                }
            }
    }
}

extension View {
    func workspacePresentation() -> some View { modifier(WorkspacePresentation()) }
}

/// A shallow frosted surface for controls inside a larger sheet or glass card.
struct GlassControlSurface: View {
    var radius: CGFloat = 9
    var raised = false
    var focused = false
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let solid = opaque || contrast == .increased
        let fill = scheme == .dark ? KeepTheme.Focus.canvas : Color.white
        let rim = scheme == .dark ? Color.white.opacity(0.19) : KeepTheme.Focus.ink.opacity(0.14)
        shape.fill(fill.opacity(solid ? 1 : raised ? 0.88 : 0.6))
            .overlay {
                shape.fill(LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.1 : 0.32), .clear],
                                          startPoint: .top, endPoint: .bottom))
            }
            .overlay {
                shape.strokeBorder(focused ? KeepTheme.Focus.pine : solid ? KeepTheme.Focus.secondary : rim,
                                   lineWidth: focused ? 2 : 1)
            }
            .shadow(color: .black.opacity(raised ? 0.1 : 0), radius: 3, y: 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
