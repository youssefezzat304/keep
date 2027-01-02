import SwiftUI

enum KeepTheme {
    enum Focus {
        static let canvas = Color("FocusCanvas")
        static let ink = Color("FocusInk")
        static let secondary = Color("FocusSecondary")
        static let pine = Color("FocusPine")
        static let todayColumn = pine.opacity(0.045)
        static let selection = Color("FocusSelection")
        static let onPine = Color("FocusOnPine")
    }

    static let background = Color("Background")
    static let paper = Color("Paper")
    static let surface = Color("Surface")
    static let ink = Color("Foreground")
    static let secondaryInk = Color("SecondaryForeground")
    static let mutedInk = Color("MutedForeground")
    static let mutedWarm = Color("MutedWarm")
    static let highlight = Color("WarmHighlight")
    static let accent = Color("AccentColor")
    static let accentStrong = Color("AccentStrong")
    static let sage = Color("Sage")
    static let flowNotchInk = Color("FlowNotchForeground")
    static let danger = Color("Danger")
    static let border = Color("Border")
    static let projectUsedColorRing = Color("ProjectUsedColorRing")
    static let controlBorder = Color("ControlBorder")
    static let focusRing = Color("FocusRing")
    static let taskBothTimerFill = Color("TaskBothTimerFill")
    static let taskBothTimerInk = Color("TaskBothTimerInk")

    static func headingFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static let cardRadius: CGFloat = 22
}

enum ButterInk {
    static let paper = adaptive(0xFBF8F3, 0x1C1B19)
    static let ink = adaptive(0x141414, 0xFFF9EE)
    static let butter = adaptive(0xFFE37A, 0x735513)
    static let lavender = adaptive(0xD1C4FF, 0x514277)
    static let peach = adaptive(0xFFBF9E, 0x80462F)
    static let blue = adaptive(0xBDDFFF, 0x244D70)

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let rgb = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(rgb >> 16) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

extension View {
    func inkPanel(_ color: Color, radius: CGFloat = 10, depth: CGFloat = 0) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background {
            shape.fill(color)
                .overlay { shape.strokeBorder(ButterInk.ink, lineWidth: 2) }
                .background { shape.fill(ButterInk.ink).offset(x: depth, y: depth) }
        }
    }
}

struct InkButtonStyle: ButtonStyle {
    var primary = false
    var selected = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(ButterInk.ink)
            .frame(minWidth: 42, minHeight: 36)
            .inkPanel(primary ? ButterInk.butter : hovered || selected ? ButterInk.blue : ButterInk.paper,
                      radius: 12, depth: primary && !configuration.isPressed ? 3 : 0)
            .overlay {
                if focused { RoundedRectangle(cornerRadius: 14).stroke(ButterInk.ink, lineWidth: 2).padding(-3) }
            }
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
            .onHover { hovered = $0 }
    }
}
