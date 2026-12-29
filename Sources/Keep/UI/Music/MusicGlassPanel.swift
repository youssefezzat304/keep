import SwiftUI

/// Samples the artwork at the controls' actual position, rather than the window's material backdrop.
struct MusicGlassPanel: ViewModifier {
    var preferences: AppPreferences
    var wallpapers: WallpaperLibrary
    var artworkSize: CGSize
    var inset: CGFloat = 16
    var artworkCoordinateSpace: String? = nil
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    @ViewBuilder func body(content: Content) -> some View {
        if reduceTransparency || preferences.glassiness == 0 {
            content.background(KeepTheme.Focus.canvas, in: shape)
                .overlay { shape.strokeBorder(KeepTheme.Focus.ink.opacity(0.13), lineWidth: 1).allowsHitTesting(false) }
        } else {
            content
                .background {
                    GeometryReader { panel in
                        let origin = artworkCoordinateSpace.map { panel.frame(in: .named($0)).origin }
                            ?? CGPoint(x: inset, y: artworkSize.height - panel.size.height - inset)
                        MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: false)
                            .frame(width: artworkSize.width, height: artworkSize.height)
                            .offset(x: -origin.x, y: -origin.y)
                            .blur(radius: 12 + 16 * (1 - preferences.glassiness), opaque: true)
                            .frame(width: panel.size.width, height: panel.size.height, alignment: .topLeading)
                            .overlay {
                                KeepTheme.Focus.canvas.opacity(1 - preferences.glassiness)
                            }
                            .overlay {
                                LinearGradient(colors: [KeepTheme.Focus.canvas.opacity(colorScheme == .dark ? 0.62 : 0.54),
                                                        KeepTheme.Focus.canvas.opacity(colorScheme == .dark ? 0.72 : 0.38)],
                                               startPoint: .top, endPoint: .bottom)
                            }
                    }
                    .clipShape(shape)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .overlay {
                    shape.strokeBorder(.white.opacity(colorScheme == .dark ? 0.24 : 0.7), lineWidth: 1).allowsHitTesting(false)
                }
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 17) }
}
