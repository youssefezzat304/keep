import SwiftUI

/// Presentation-only opt-in. Shared views retain their original appearance by default.
enum KeepVisualStyle {
    case standard
    case amber
}

extension EnvironmentValues {
    @Entry var keepVisualStyle: KeepVisualStyle = .standard

    var keepPalette: KeepTheme.Palette { KeepTheme.Palette(style: keepVisualStyle) }
}

extension KeepTheme {
    struct Palette {
        let style: KeepVisualStyle

        var background: Color { style == .amber ? Color("AmberBackground") : KeepTheme.background }
        var paper: Color { style == .amber ? Color("AmberPaper") : KeepTheme.paper }
        var surface: Color { style == .amber ? Color("AmberSurface") : KeepTheme.surface }
        var ink: Color { style == .amber ? Color("AmberForeground") : KeepTheme.ink }
        var secondaryInk: Color { style == .amber ? mutedInk : KeepTheme.secondaryInk }
        var mutedInk: Color { style == .amber ? Color("AmberMutedForeground") : KeepTheme.mutedInk }
        var accentStrong: Color { style == .amber ? Color("AmberAccent") : KeepTheme.accentStrong }
        var actionInk: Color { style == .amber ? Color("AmberAccentForeground") : KeepTheme.surface }
        var border: Color { style == .amber ? Color("AmberBorder") : KeepTheme.border }
        var controlBorder: Color { style == .amber ? Color("AmberControlBorder") : KeepTheme.controlBorder }
        var focusRing: Color { style == .amber ? Color("AmberFocusRing") : KeepTheme.focusRing }
        var mutedWarm: Color { style == .amber ? border : KeepTheme.mutedWarm }

        func headingFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
            style == .amber ? .system(size: size, weight: weight) : KeepTheme.headingFont(size: size, weight: weight)
        }
    }
}

private struct KeepCardElevation: ViewModifier {
    @Environment(\.keepVisualStyle) private var style
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background {
            if style == .amber && colorScheme == .light {
                RoundedRectangle(cornerRadius: KeepTheme.cardRadius)
                    .fill(Color("AmberSurface"))
                    .shadow(color: Color("AmberShadow").opacity(0.08), radius: 14, x: 0, y: 6)
                    .allowsHitTesting(false)
            }
        }
    }
}

extension View {
    func keepCardElevation() -> some View { modifier(KeepCardElevation()) }

    /// Presentation boundaries must not inherit Focus's opt-in colors or tint.
    func keepStandardPresentation() -> some View {
        environment(\.keepVisualStyle, .standard)
            .foregroundStyle(KeepTheme.ink)
            .tint(KeepTheme.accentStrong)
    }
}
