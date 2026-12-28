import SwiftUI

struct MusicPlayerCard: View {
    @Bindable var player: MusicPlayerModel
    var preferences = AppPreferences()
    var wallpapers = WallpaperLibrary()
    var onEnterZen: (() -> Void)? = nil
    var wallpaperIsActive = true
    var inFocus = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var showsSavedChannels = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var favoriteTarget: MusicChannel? { player.selectedChannel ?? player.track?.artistChannel }
    private var isFavorite: Bool { favoriteTarget.map { target in preferences.snapshot.channels.contains { $0.id == target.id } } ?? false }

    var body: some View {
        if inFocus {
            focusPlayer
        } else {
            standardPlayer
        }
    }

    private var focusPlayer: some View {
        ZStack(alignment: .bottom) {
            if preferences.wallpaperSource == .cozy {
                GeometryReader { geo in
                    Image("FocusForest").resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height).clipped()
                        .accessibilityHidden(true)
                }
            } else {
                MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: wallpaperIsActive)
            }
            LinearGradient(stops: [.init(color: KeepTheme.Focus.canvas, location: 0),
                                   .init(color: .clear, location: 0.48)],
                           startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 3) {
                status
                HStack(spacing: 6) {
                    Image(systemName: "waveform").font(.title2)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(player.track?.title ?? player.selectedChannel?.name ?? "All Lofi")
                            .font(.system(size: 15, weight: .semibold)).lineLimit(1)
                            .help(player.track?.title ?? "Audius")
                        if let url = player.track?.permalink ?? player.selectedChannel?.url ?? URL(string: "https://audius.co") {
                            Link(player.track?.artist ?? "Audius", destination: url)
                                .buttonStyle(.plain).lineLimit(1).help("Open Audius")
                        }
                    }
                    Spacer(minLength: 0)
                    favoriteActions
                        .popover(isPresented: $showsSavedChannels) {
                            VStack {
                                savedHeading(showsActions: false)
                                savedList(height: 180)
                            }
                            .frame(width: 290).padding().background(KeepTheme.surface).foregroundStyle(KeepTheme.ink)
                        }
                    transport
                }
            }
            .foregroundStyle(.white).tint(.white)
            .padding(.horizontal, 18).padding(.bottom, 14)
            .background {
                if reduceTransparency { Color.black }
                else {
                    LinearGradient(colors: [.clear, .black.opacity(0.65), .black.opacity(0.75)],
                                   startPoint: .top, endPoint: .bottom).padding(.top, -60)
                }
            }
        }
        .clipped()
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture(count: 2).onEnded {
            if wallpaperIsActive { onEnterZen?() }
        })
        .accessibilityAction(named: "Previous wallpaper") { wallpapers.previous() }
        .accessibilityAction(named: "Next wallpaper") { wallpapers.next() }
    }

    private var standardPlayer: some View {
        GeometryReader { geometry in
            // Reserve outer padding (32), the artwork header (46), and its gap (12).
            // The drawer only consumes the space already allocated to this card.
            let panelHeight = max(0, geometry.size.height - 90)
            ZStack(alignment: .bottom) {
                MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: wallpaperIsActive)
                    .frame(width: geometry.size.width, height: geometry.size.height)

                VStack(alignment: .leading, spacing: 12) {
                    artworkHeader
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: 10) {
                        if showsSavedChannels {
                            ViewThatFits(in: .vertical) {
                                VStack(alignment: .leading, spacing: 10) {
                                    savedHeading(showsActions: false)
                                    savedList(height: 160)
                                    Divider().overlay(KeepTheme.border).allowsHitTesting(false)
                                    playbackControls
                                }
                                .fixedSize(horizontal: false, vertical: true)

                                VStack(alignment: .leading, spacing: 10) {
                                    savedHeading(showsActions: true)
                                    // Reserve the heading (36), gap (10), and glass padding (32).
                                    savedList(height: max(1, panelHeight - 78))
                                }
                            }
                            .transition(.opacity)
                        } else {
                            playbackControls.transition(.opacity)
                        }
                    }
                    .padding(16)
                    .modifier(MusicGlassPanel(preferences: preferences, wallpapers: wallpapers, artworkSize: geometry.size))
                    .frame(maxHeight: panelHeight, alignment: .bottom)
                }
                .padding(16)
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .foregroundStyle(KeepTheme.ink)
            .clipShape(RoundedRectangle(cornerRadius: KeepTheme.cardRadius))
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 288, maxHeight: .infinity)
        .contentShape(RoundedRectangle(cornerRadius: KeepTheme.cardRadius))
        .simultaneousGesture(TapGesture(count: 2).onEnded {
            if wallpaperIsActive { onEnterZen?() }
        })
        .accessibilityAction(named: "Previous wallpaper") { wallpapers.previous() }
        .accessibilityAction(named: "Next wallpaper") { wallpapers.next() }
    }

    private var artworkHeader: some View {
        HStack {
            if let url = player.track?.permalink ?? player.selectedChannel?.url ?? URL(string: "https://audius.co") {
                Link(destination: url) {
                    HStack(spacing: 5) {
                        Text("Audius")
                        Image(systemName: "arrow.up.right").font(.system(size: 10, weight: .medium))
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KeepTheme.accentStrong)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(KeepTheme.paper.opacity(0.95), in: Capsule())
                }
                .buttonStyle(.plain).accessibilityLabel("Open Audius").help("Open Audius")
            }
            Spacer(minLength: 4)
            Button { onEnterZen?() } label: {
                Image(systemName: "chevron.up.chevron.right.chevron.down.chevron.left")
                    .font(.system(size: 22, weight: .light))
                    .frame(width: 46, height: 46)
                    .background(KeepTheme.paper.opacity(0.85), in: Circle())
            }
            .buttonStyle(MusicControlStyle(isCircular: true)).disabled(onEnterZen == nil)
            .accessibilityLabel("Enter Zen mode")
            .help("Enter full-screen Zen mode")
        }
        .frame(height: 46)
    }

    private var playbackControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(player.track?.title ?? "Slow afternoons")
                        .font(KeepTheme.headingFont(size: 23))
                        .lineLimit(1)
                        .help(player.track?.title ?? "Audius")
                    Text(player.track?.artist ?? "Lofi for a little focus")
                        .font(.system(size: 12))
                        .foregroundStyle(KeepTheme.secondaryInk)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                favoriteActions
            }
            status
            transport
        }
    }

    private var transport: some View {
        HStack(spacing: inFocus ? 0 : 8) {
            musicControl("backward.end.fill", label: "Previous track", disabled: !player.canSkip) { player.previous() }
            Button { player.togglePlayback() } label: {
                Image(systemName: player.wantsPlayback ? "pause.fill" : "play.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(inFocus ? .white : KeepTheme.paper)
                    .frame(width: 42, height: 42)
                    .background(inFocus ? .clear : KeepTheme.ink, in: Circle())
            }
            .buttonStyle(MusicControlStyle(isCircular: true))
            .accessibilityLabel(player.wantsPlayback ? "Pause music" : "Play music")
            .help(player.wantsPlayback ? "Pause music" : "Play music")
            musicControl("forward.end.fill", label: "Next track", disabled: !player.canSkip) { player.next() }
            if !inFocus { Spacer(minLength: 4) }
            musicControl(player.volume == 0 ? "speaker.slash" : "speaker.wave.2", label: player.volume == 0 ? "Unmute music" : "Mute music") {
                player.toggleMute()
            }
            .disabled(!preferences.canEdit)
            Slider(value: $player.volume, in: 0...1)
                .frame(minWidth: 55, idealWidth: 80, maxWidth: inFocus ? 65 : 100)
                .tint(inFocus ? .white : KeepTheme.accentStrong)
                .accessibilityLabel("Music volume")
                .accessibilityValue("\(Int(player.volume * 100)) percent")
                .disabled(!preferences.canEdit)
        }
    }

    @ViewBuilder private var favoriteActions: some View {
        HStack(spacing: 2) {
            musicControl(isFavorite ? "heart.fill" : "heart", label: isFavorite ? "Unsave current artist or playlist" : "Save current artist or playlist", disabled: favoriteTarget == nil || !preferences.canEdit) {
                guard let target = favoriteTarget else { return }
                if isFavorite { preferences.removeChannel(target) }
                else { preferences.saveChannel(target) }
            }
            .foregroundStyle(inFocus ? .white : KeepTheme.accentStrong)
            .accessibilityValue(favoriteTarget.map { "\($0.name), \(isFavorite ? "saved" : "not saved")" } ?? "Play music to discover an artist")
            musicControl("list.bullet", label: "Saved music") {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { showsSavedChannels.toggle() }
            }
            .foregroundStyle(inFocus ? .white : showsSavedChannels ? KeepTheme.accentStrong : KeepTheme.ink)
            .background(KeepTheme.mutedWarm.opacity(showsSavedChannels ? 0.5 : 0), in: Circle())
            .accessibilityValue(showsSavedChannels ? "Expanded" : "Collapsed")
        }
    }

    private func savedHeading(showsActions: Bool) -> some View {
        HStack(spacing: 8) {
            Text("Your listens").font(KeepTheme.headingFont(size: 21))
                .lineLimit(1).minimumScaleFactor(0.75)
            Text("\(preferences.snapshot.channels.count + 1)").font(.system(size: 12)).foregroundStyle(KeepTheme.secondaryInk)
            Spacer(minLength: 4)
            if showsActions { favoriteActions }
        }
        .frame(height: 36)
    }

    private func savedList(height: CGFloat) -> some View {
        KeepScrollView {
            VStack(alignment: .leading, spacing: 6) {
                savedSourceRow(nil)
                ForEach(preferences.snapshot.channels) { channel in
                    savedSourceRow(channel)
                }
            }
        }
        .frame(height: height)
        .accessibilityLabel("Audius listens")
    }

    private func savedSourceRow(_ channel: MusicChannel?) -> some View {
        let selected = player.selectedChannel?.id == channel?.id
        return Button { player.playAudiusSource(channel) } label: {
            HStack(spacing: 10) {
                Image(systemName: channel?.symbol ?? "waveform").font(.system(size: 17)).frame(width: 22)
                VStack(alignment: .leading, spacing: 3) {
                    Text(channel?.name ?? "All Lofi").font(.system(size: 13, weight: .medium)).lineLimit(1)
                    Text(channel?.subtitle ?? "Discover lofi music").font(.system(size: 11)).foregroundStyle(KeepTheme.secondaryInk)
                }
                Spacer(minLength: 4)
                Image(systemName: selected ? "checkmark" : "play.fill")
                    .font(.system(size: 11))
            }
            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(KeepTheme.paper.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(MusicControlStyle()).disabled(!preferences.canEdit)
        .accessibilityLabel(channel.map { "Play saved \($0.subtitle.lowercased()): \($0.name)" } ?? "Play All Lofi")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder private var status: some View {
        switch player.state {
        case .failed(let failure):
            VStack(alignment: .leading, spacing: 5) {
                Label(failure.message, systemImage: failure == .connection ? "wifi.exclamationmark" : "exclamationmark.triangle")
                    .font(.system(size: 12))
                    .foregroundStyle(inFocus ? .white : KeepTheme.accentStrong)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Retry") { player.retry() }
                    .font(.system(size: 12, weight: .medium))
                    .tint(inFocus ? .white : KeepTheme.accentStrong)
                    .help("Retry loading music")
            }
        case .loading:
            HStack(spacing: 7) {
                ProgressView().controlSize(.small)
                Text(player.track == nil ? "Finding your next listen…" : "Connecting to the stream…")
            }
            .font(.system(size: 12))
            .foregroundStyle(inFocus ? .white : KeepTheme.secondaryInk)
            .accessibilityElement(children: .combine)
        case .idle:
            EmptyView()
        case .paused, .playing:
            Text(player.state == .playing ? "Playing · Audius" : "Paused · Take your time")
                .font(.system(size: 12))
                .foregroundStyle(inFocus ? .white : KeepTheme.secondaryInk)
        }
    }

    private func musicControl(_ symbol: String, label: String, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14))
                .frame(width: 36, height: 36)
                .contentShape(Circle())
        }
        .buttonStyle(MusicControlStyle(isCircular: true))
        .disabled(disabled)
        .accessibilityLabel(label)
        .help(label)
    }
}

private struct MusicControlStyle: ButtonStyle {
    var isCircular = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .background {
                if isCircular { Circle().fill(KeepTheme.mutedWarm.opacity(configuration.isPressed ? 0.5 : hovered ? 0.3 : 0)) }
                else { RoundedRectangle(cornerRadius: 8).fill(KeepTheme.mutedWarm.opacity(configuration.isPressed ? 0.5 : hovered ? 0.3 : 0)) }
            }
            .overlay {
                if isCircular { Circle().strokeBorder(isFocused ? KeepTheme.focusRing : .clear, lineWidth: 2).allowsHitTesting(false) }
                else { RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? KeepTheme.focusRing : .clear, lineWidth: 2).allowsHitTesting(false) }
            }
            .onHover { hovered = $0 }
    }
}

#Preview {
    MusicPlayerCard(player: MusicPlayerModel()).padding().frame(width: 450, height: 330)
}
