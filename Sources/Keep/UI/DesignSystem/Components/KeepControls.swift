import SwiftUI

/// Shared glass controls, with native button/menu behavior and visible keyboard focus.
struct KeepButtonStyle: ButtonStyle {
    enum Emphasis { case primary, secondary, quiet, plain, selected, informational, success }
    var emphasis: Emphasis = .secondary
    var cornerRadius: CGFloat = 9
    var animatesFeedback = true
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background {
                switch emphasis {
                case .primary:
                    shape.fill(KeepTheme.Focus.pine)
                case .informational:
                    shape.fill(KeepTheme.mistBlue)
                case .success:
                    shape.fill(KeepTheme.sage)
                case .secondary, .selected:
                    GlassControlSurface(radius: cornerRadius, raised: hovered || emphasis == .selected)
                case .plain:
                    shape.fill(hovered ? KeepTheme.Focus.ink.opacity(0.08) : .clear)
                case .quiet:
                    shape.fill(KeepTheme.Focus.ink.opacity(hovered ? 0.1 : 0.045))
                }
            }
            .overlay {
                if focused {
                    shape.strokeBorder(KeepTheme.Focus.pine, lineWidth: 2)
                        .padding(-2).allowsHitTesting(false)
                }
            }
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.5)
            .contentShape(shape)
            .onHover { hovered = $0 }
            .keepMotion(KeepMotion.hover, value: animatesFeedback && hovered)
            .keepPress(animatesFeedback && configuration.isPressed)
    }

    private var ink: Color {
        switch emphasis {
        case .primary: KeepTheme.Focus.onPine
        case .informational: KeepTheme.informationInk
        case .success: KeepTheme.sageInk
        case .selected: KeepTheme.Focus.pine
        case .secondary, .quiet, .plain: KeepTheme.Focus.ink
        }
    }
}

/// Keep segment widths stable when the raised selection moves.
struct KeepSegmentedPicker<Value: Hashable>: View {
    let label: String
    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                Button(title(option)) { selection = option }
                    .fixedSize(horizontal: true, vertical: false)
                    .buttonStyle(KeepButtonStyle(emphasis: selection == option ? .selected : .plain))
                    .accessibilityLabel("\(label): \(title(option))")
                    .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
        .padding(3).background(KeepTheme.Focus.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain).accessibilityLabel(label)
    }
}

struct KeepSelectionMenu<Value: Hashable>: View {
    let label: String
    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String
    @State private var isPresented = false

    var body: some View {
        if options.count == 2 {
            KeepSegmentedPicker(label: label, selection: $selection, options: options, title: title)
        } else {
            Button { isPresented.toggle() } label: {
                HStack(spacing: 12) {
                    Text(title(selection)).lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").keepChevron(isPresented).font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(KeepTheme.Focus.pine)
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(KeepButtonStyle())
            .accessibilityLabel(label).accessibilityValue(title(selection))
            .popover(isPresented: $isPresented) {
                KeepOptionList(label: label, options: options, selection: selection, title: title) { option in
                    selection = option; isPresented = false
                }
                .onExitCommand { isPresented = false }
            }
        }
    }
}

/// Themed dropdown contents with complete row hit areas and native button accessibility.
struct KeepOptionList<Value: Hashable>: View {
    let label: String
    let options: [Value]
    let selection: Value
    let title: (Value) -> String
    let onSelect: (Value) -> Void
    @FocusState private var focused: Value?

    var body: some View {
        ScrollViewReader { reader in
            KeepScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(options, id: \.self) { option in
                        Button { onSelect(option) } label: {
                            HStack(spacing: 10) {
                                Text(title(option)).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 8)
                                Image(systemName: "checkmark").opacity(option == selection ? 1 : 0)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }
                        .buttonStyle(KeepButtonStyle(emphasis: option == selection ? .selected : .plain))
                        .focused($focused, equals: option)
                        .accessibilityAddTraits(option == selection ? .isSelected : [])
                        .id(option)
                    }
                }.padding(8)
            }
            .frame(width: 260, height: CGFloat(min(options.count, 7)) * 38 + 12)
            .workspacePresentation()
            .accessibilityElement(children: .contain).accessibilityLabel(label)
            .onAppear { focused = selection; reader.scrollTo(selection) }
            .onChange(of: focused) { _, value in if let value { reader.scrollTo(value) } }
            .onKeyPress(.downArrow) { moveFocus(1); return .handled }
            .onKeyPress(.upArrow) { moveFocus(-1); return .handled }
        }
    }
    private func moveFocus(_ step: Int) {
        guard !options.isEmpty else { return }
        let index = options.firstIndex(of: focused ?? selection) ?? 0
        focused = options[(index + step + options.count) % options.count]
    }
}

struct KeepInputStyle: ViewModifier {
    var font = Font.system(size: 13)
    var height: CGFloat = 36
    var focus: FocusState<Bool>.Binding?
    @FocusState private var localFocus: Bool

    func body(content: Content) -> some View {
        let binding = focus ?? $localFocus
        content.textFieldStyle(.plain)
            .font(font)
            .foregroundStyle(KeepTheme.Focus.ink)
            .tint(KeepTheme.Focus.pine)
            .focused(binding)
            .padding(.horizontal, 10).frame(minHeight: height)
            .background { GlassControlSurface(focused: binding.wrappedValue) }
    }
}

struct KeepCheckboxStyle: ToggleStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(configuration.isOn ? KeepTheme.Focus.pine : KeepTheme.Focus.canvas)
                    .frame(width: 19, height: 19)
                    .overlay {
                        RoundedRectangle(cornerRadius: 5).strokeBorder(focused || configuration.isOn ? KeepTheme.Focus.pine : KeepTheme.Focus.secondary, lineWidth: focused ? 2 : 1)
                    }
                    .overlay {
                        if configuration.isOn { Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(KeepTheme.Focus.onPine) }
                    }
                configuration.label.font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.ink)
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain).opacity(enabled ? 1 : 0.5)
        .accessibilityValue(configuration.isOn ? "Checked" : "Unchecked")
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
