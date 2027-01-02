import SwiftUI

extension FocusProject {
    var accentColor: Color { accent.color }

    func labelColor(in environment: EnvironmentValues) -> Color {
        KeepTheme.readableAccent(accentColor, on: [KeepTheme.paper, KeepTheme.surface, KeepTheme.mutedWarm], environment: environment)
    }
}

extension FocusProject.Accent {
    var gradient: LinearGradient {
        LinearGradient(colors: [color.mix(with: .white, by: 0.36), color, color.mix(with: .black, by: 0.22)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var color: Color {
        switch self {
        case .neutral: KeepTheme.mutedInk
        default: Color("Project\(rawValue.prefix(1).uppercased())\(rawValue.dropFirst())")
        }
    }
}

extension FocusProject.Accent {
    // Calendar groups related catalog hues without changing saved project colors.
    var calendarColors: (fill: Color, edge: Color) {
        switch self {
        case .sage, .teal, .seafoam, .eucalyptus, .olive, .moss, .fern:
            (Color("CalendarMintFill"), Color("CalendarMintEdge"))
        case .mistBlue, .periwinkle, .denim, .slate, .stone:
            (Color("CalendarBlueFill"), Color("CalendarBlueEdge"))
        case .butter, .apricot, .peach, .honey, .ochre, .sand, .taupe, .cocoa, .walnut:
            (Color("CalendarGoldFill"), Color("CalendarGoldEdge"))
        case .habits, .terracotta, .rust, .clay, .rose, .dustyRose, .mauve, .plum, .lavender, .lilac:
            (Color("CalendarLilacFill"), Color("CalendarLilacEdge"))
        case .neutral:
            (KeepTheme.Focus.canvas, KeepTheme.Focus.secondary)
        }
    }
}

struct DashboardFolder: View {
    let project: FocusProject

    var body: some View {
        Image(systemName: "folder.fill")
            .foregroundStyle(ButterInk.paper.mix(with: project.accentColor, by: 0.48))
            .overlay { Image(systemName: "folder").foregroundStyle(ButterInk.ink) }
            .accessibilityHidden(true)
    }
}
