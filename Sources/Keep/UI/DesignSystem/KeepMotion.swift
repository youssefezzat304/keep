import SwiftUI

enum KeepMotion {
    static let hover = Animation.easeOut(duration: 0.12)
    static let press = Animation.easeOut(duration: 0.1)
    static let selection = Animation.smooth(duration: 0.22)
    static let page = Animation.easeInOut(duration: 0.2)
    static let navigation = Animation.easeInOut(duration: 0.25)
    static let expand = Animation.smooth(duration: 0.28)
    static let progress = Animation.easeOut(duration: 0.55)
}

extension EnvironmentValues {
    @Entry var keepPageVisible = true
}

extension View {
    func keepMotion<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(MotionChange(animation: animation, value: value))
    }

    func keepPress(_ pressed: Bool) -> some View {
        scaleEffect(pressed ? 0.97 : 1).keepMotion(KeepMotion.press, value: pressed)
    }

    func keepNumber(_ value: String, countsDown: Bool = false) -> some View {
        contentTransition(.numericText(countsDown: countsDown)).keepMotion(KeepMotion.page, value: value)
    }

    func keepSymbol() -> some View {
        modifier(SymbolChange())
    }

    func keepChevron(_ expanded: Bool) -> some View {
        rotationEffect(.degrees(expanded ? 180 : 0)).keepMotion(KeepMotion.selection, value: expanded)
    }

    func keepReveal(index: Int = 0, scale: CGFloat = 1, stagger: Double = 0.035) -> some View {
        modifier(Reveal(index: index, scale: scale, stagger: stagger))
    }

    func keepSlide<V: Comparable>(_ value: V) -> some View {
        modifier(DirectionalChange(value: value))
    }
}

private struct SymbolChange: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        content.contentTransition(reduced ? .identity : .symbolEffect(.replace))
    }
}

private struct MotionChange<Value: Equatable>: ViewModifier {
    let animation: Animation
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduced
    func body(content: Content) -> some View {
        content.animation(reduced ? nil : animation, value: value)
    }
}

private struct Reveal: ViewModifier {
    let index: Int
    let scale: CGFloat
    let stagger: Double
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.keepPageVisible) private var visible
    @State private var appeared = false

    func body(content: Content) -> some View {
        let shown = reduced || appeared
        content.opacity(shown ? 1 : 0).scaleEffect(shown ? 1 : scale)
            .keepMotion(.easeOut(duration: 0.27).delay(min(0.32, Double(index) * stagger)), value: appeared)
            .onChange(of: visible, initial: true) { _, active in
                if active { appeared = true }
            }
    }
}

private struct DirectionalChange<Value: Comparable>: ViewModifier {
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var distance: CGFloat = 0
    @State private var trigger = false

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: CGFloat.zero, trigger: trigger) { [reduced, distance] view, amount in
            view.offset(x: reduced ? 0 : distance * amount)
                .opacity(reduced ? 1 : 1 - 0.28 * amount)
        } keyframes: { _ in
            MoveKeyframe(CGFloat(1))
            CubicKeyframe(CGFloat.zero, duration: 0.25)
        }
        .onChange(of: value) { old, new in
            guard !reduced else { return }
            distance = new > old ? 12 : -12
            trigger.toggle()
        }
    }
}

/// Resolve a chart's entrance once, even when its parent was mounted offscreen.
struct KeepProgress<Content: View>: View {
    @ViewBuilder let content: (CGFloat) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.keepPageVisible) private var visible
    @State private var entered = false

    var body: some View {
        content(reduced || entered ? 1 : 0)
            .keepMotion(KeepMotion.progress, value: entered)
            .onChange(of: visible, initial: true) { _, active in
                if active { entered = true }
            }
    }
}

struct KeepPulse: ViewModifier {
    let active: Bool
    var strength: CGFloat = 0.06
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var trigger = false

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: CGFloat(1), trigger: trigger) { [reduced] view, scale in
            view.scaleEffect(reduced ? 1 : scale)
        } keyframes: { _ in
            CubicKeyframe(1 + strength, duration: 0.12)
            CubicKeyframe(CGFloat(1), duration: 0.2)
        }
        .onChange(of: active) { _, new in
            if new && !reduced { trigger.toggle() }
        }
    }
}
