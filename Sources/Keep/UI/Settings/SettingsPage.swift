import SwiftUI

enum SettingsPage: String, CaseIterable {
    case general = "General"
    case appearance = "Appearance"
    case timers = "Timers"
    case music = "Music"
    case data = "Data & Backups"
    case about = "About"

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .appearance: "paintbrush"
        case .timers: "timer"
        case .music: "music.note"
        case .data: "externaldrive"
        case .about: "info.circle"
        }
    }
}

struct ThemeThumbnail: View {
    let choice: AppAppearance

    var body: some View {
        GeometryReader { bounds in
            miniature(dark: choice == .dark)
                .overlay(alignment: .trailing) {
                    if choice == .system {
                        miniature(dark: true)
                            .mask { HStack(spacing: 0) { Color.clear; Color.white } }
                    }
                }
                .frame(width: bounds.size.width, height: bounds.size.height)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(.primary.opacity(0.13)) }
                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
        }
        .frame(height: 90)
        .accessibilityHidden(true)
    }

    private func miniature(dark: Bool) -> some View {
        let surface = dark ? Color.black : Color.white
        let ink = dark ? Color.white : Color.black
        return VStack(spacing: 0) {
            HStack(spacing: 3) {
                ForEach([Color.red, .yellow, .green], id: \.self) { color in
                    Circle().fill(color).frame(width: 5, height: 5)
                }
                Spacer()
            }
            .padding(6).background(surface.opacity(0.8))
            HStack(spacing: 6) {
                ForEach([true, false], id: \.self) { sidebar in
                    VStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule().fill(ink.opacity(0.23)).frame(height: 5)
                        }
                    }
                    .padding(6).frame(maxHeight: .infinity)
                    .frame(maxWidth: sidebar ? 36 : .infinity)
                    .background(surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 5))
                }
            }
            .padding(7)
        }
        .background {
            Image("FocusForest").resizable().scaledToFill()
                .overlay(.black.opacity(dark ? 0.55 : 0.05))
        }
    }
}
