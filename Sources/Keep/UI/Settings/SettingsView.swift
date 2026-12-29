import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

struct SettingsView: View {
    @Bindable var preferences: AppPreferences
    @Bindable var player: MusicPlayerModel
    var wallpapers: WallpaperLibrary
    var loginItem = LoginItemModel()
    var updater = AppUpdater()
    var backup: BackupModel?
    var exportCapture: SnapshotCapture?
    var importer: ImportCoordinator?
    var isVisible = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var choosingFolder = false
    @State private var importError: String?
    @State private var channelURL = ""
    @State private var channelError: String?
    @State private var addingChannel = false
    @State private var channelRequest: Task<Void, Never>?

    @State var page: SettingsPage = .appearance
    @FocusState private var focusedPage: SettingsPage?

    var body: some View {
        GeometryReader { bounds in
            let compact = bounds.size.width < 820
            VStack(alignment: .leading, spacing: compact ? 12 : 18) {
                Text("Settings").font(.system(size: compact ? 27 : 34, weight: .bold))
                    .padding(.horizontal, compact ? 6 : 18)
                if let error = preferences.persistenceError {
                    HStack {
                        Text(error).fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Button("Retry") { preferences.retryPersistence() }
                    }
                    .font(.system(size: 13)).padding(14)
                    .background(KeepTheme.Focus.selection, in: RoundedRectangle(cornerRadius: 12))
                }
                HStack(spacing: 0) {
                    sidebar(compact: compact)
                    Divider()
                    ZStack {
                        if page != .data {
                            pageScroll(page) { controls }.id(page)
                        }
                        // Preserve the export form and its window bridge between sections.
                        pageScroll(.data) {
                            if let exportCapture { ExportSettingsView(capture: exportCapture) }
                            if let importer { ImportSettingsView(model: importer) }
                            if let backup { BackupSettingsView(backup: backup) }
                        }
                        .opacity(page == .data ? 1 : 0)
                        .allowsHitTesting(page == .data)
                        .accessibilityHidden(page != .data)
                    }
                }
                .background { WorkspaceGlass(tintOpacity: 0.32) }
            }
            .padding(compact ? 12 : 20)
        }
        .buttonStyle(KeepButtonStyle())
        .foregroundStyle(KeepTheme.Focus.ink)
        .tint(KeepTheme.Focus.pine)
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): importError = nil; wallpapers.chooseFolder(url, preferences: preferences)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { importError = "The folder couldn’t be selected. Please try again." }
            }
        }
        .onDisappear { channelRequest?.cancel() }
        .task(id: isVisible) {
            if isVisible { loginItem.refresh() }
        }
        .onChange(of: scenePhase) { _, phase in
            if isVisible, phase == .active { loginItem.refresh() }
        }
    }

    private func sidebar(compact: Bool) -> some View {
        VStack(spacing: 5) {
            ForEach(SettingsPage.allCases, id: \.self) { item in
                Button { page = item } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 17)).frame(width: 22)
                            .foregroundStyle(page == item ? KeepTheme.Focus.pine : KeepTheme.Focus.ink)
                        if !compact { Text(item.rawValue).font(.system(size: 14, weight: page == item ? .semibold : .medium)) }
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: compact ? .center : .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .background { if page == item { WorkspaceGlass(radius: 12, emphasized: true) } }
                .focused($focusedPage, equals: item)
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(focusedPage == item ? KeepTheme.Focus.pine : .clear, lineWidth: 2) }
                .accessibilityLabel(item.rawValue).help(item.rawValue)
                .accessibilityAddTraits(page == item ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: compact ? 76 : 212)
    }

    private func pageScroll<Content: View>(_ item: SettingsPage, @ViewBuilder content: () -> Content) -> some View {
        KeepScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(item.rawValue).font(.system(size: 25, weight: .bold)).accessibilityAddTraits(.isHeader)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
        }
    }

    @ViewBuilder private var controls: some View {
        switch page {
        case .appearance:
            Group {
                section("Theme", symbol: "circle.lefthalf.filled") { appearanceChoices }
                wallpaper
                section("Music player", symbol: "rectangle.on.rectangle") { glassSettings }
            }.disabled(!preferences.canEdit)
        case .general: general
        case .timers:
            section("Timer controls", symbol: "timer") { TimerSettingsControls(preferences: preferences) }
        case .music: channels.disabled(!preferences.canEdit)
        case .about: updates
        case .data: EmptyView()
        }
    }

    private var wallpaper: some View {
        section("Wallpaper", symbol: "photo") {
            settingRow("Source") {
                Picker("Wallpaper source", selection: $preferences.wallpaperSource) {
                    ForEach(WallpaperSource.allCases, id: \.self) { Text($0.title).tag($0) }
                }.labelsHidden().pickerStyle(.menu).frame(width: 190)
            }

            MusicArtworkView(preferences: preferences, wallpapers: wallpapers, animates: false)
                .frame(height: 116)
                .clipShape(RoundedRectangle(cornerRadius: 11))
            HStack(spacing: 10) {
                Image(systemName: "folder").foregroundStyle(KeepTheme.Focus.pine)
                VStack(alignment: .leading, spacing: 4) {
                    Text(preferences.snapshot.folderName ?? "No wallpaper folder selected")
                        .font(.system(size: 13, weight: .medium)).lineLimit(1)
                    Text("Images and MP4 videos")
                        .font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
                }
                Spacer(minLength: 8)
                Button(preferences.snapshot.folderBookmark == nil ? "Choose folder…" : "Change…") { choosingFolder = true }
                if preferences.snapshot.folderBookmark != nil {
                    Button { preferences.clearFolder() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Remove wallpaper folder").help("Remove wallpaper folder")
                }
            }
            if let error = importError ?? wallpapers.error {
                HStack(alignment: .top) {
                    Text(error).font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.pine)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if preferences.wallpaperSource == .folder, preferences.snapshot.folderBookmark != nil {
                        Button("Retry") { importError = nil; wallpapers.retry(preferences: preferences) }
                    }
                }
            } else if preferences.wallpaperSource == .folder {
                Text(wallpapers.isLoading ? "Opening your wallpapers…" : "\(wallpapers.count) wallpapers")
                    .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
            }

            if preferences.wallpaperSource == .folder {
                VStack(alignment: .leading, spacing: 16) {
                    settingRow("Order") {
                        Picker("Wallpaper order", selection: $preferences.wallpaperOrder) {
                            ForEach(WallpaperOrder.allCases, id: \.self) { Text($0.title).tag($0) }
                        }.labelsHidden().pickerStyle(.segmented)
                    }
                    settingRow("Change wallpaper") {
                        Picker("Wallpaper rotation", selection: $preferences.wallpaperRotationTrigger) {
                            ForEach(WallpaperRotationTrigger.allCases, id: \.self) { Text($0.title).tag($0) }
                        }.labelsHidden().pickerStyle(.segmented)
                    }
                    if preferences.wallpaperRotationTrigger == .interval {
                        settingRow("Change every") {
                            Picker("Wallpaper rotation interval", selection: $preferences.wallpaperIntervalChoice) {
                                ForEach(WallpaperIntervalChoice.all, id: \.self) { Text($0.title).tag($0) }
                            }.labelsHidden().pickerStyle(.menu).frame(width: 190)
                        }
                        if preferences.wallpaperIntervalChoice == .custom {
                            WallpaperIntervalEditor(preferences: preferences)
                        }
                    }
                }
                .font(.system(size: 13))
                .controlSize(.small)
                helper("Use ⌘⌥← and ⌘⌥→ in Focus or Zen to change wallpapers, including while typing.")
            }
        }
    }

    private var channels: some View {
        section("Saved Audius channels", symbol: "bookmark") {
            HStack(spacing: 10) {
                TextField("Paste an Audius artist or playlist link…", text: $channelURL)
                    .modifier(KeepInputStyle())
                    .accessibilityLabel("Audius artist or playlist link")
                    .onSubmit { addChannel() }
                if addingChannel { ProgressView().controlSize(.small).accessibilityLabel("Saving Audius channel") }
                Button("Save channel") { addChannel() }
                    .buttonStyle(KeepButtonStyle(emphasis: .primary))
                    .disabled(addingChannel || channelURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if let channelError { Text(channelError).font(.system(size: 12)).foregroundStyle(KeepTheme.danger) }
            if preferences.snapshot.channels.isEmpty {
                Text("Your favorite listens will live here.")
                    .font(.system(size: 13)).foregroundStyle(KeepTheme.Focus.secondary).padding(.vertical, 4)
            }
            ForEach(preferences.snapshot.channels) { channel in
                HStack(spacing: 12) {
                    Image(systemName: channel.symbol).font(.system(size: 19)).foregroundStyle(KeepTheme.Focus.pine)
                    VStack(alignment: .leading, spacing: 3) {
                        Link(channel.name, destination: channel.url)
                            .buttonStyle(.plain)
                            .font(.system(size: 14, weight: .medium)).lineLimit(1).foregroundStyle(KeepTheme.Focus.ink)
                        Text(channel.subtitle).font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
                    }
                    Spacer(minLength: 8)
                    if player.selectedChannel?.id == channel.id {
                        Text("Selected").font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
                    }
                    Button { select(channel, autoplay: true) } label: { Label("Play", systemImage: "play.fill") }
                        .accessibilityLabel("Play \(channel.name)")
                    Button {
                        if player.selectedChannel?.id == channel.id { player.selectChannel(nil) }
                        preferences.removeChannel(channel)
                    } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Remove saved channel \(channel.name)").help("Remove saved channel")
                }.padding(.vertical, 6)
            }
        }
    }

    @ViewBuilder private var general: some View {
        section("Menu bar", symbol: "menubar.rectangle") {
            settingToggle("Show Keep in the menu bar", isOn: $preferences.menuBarEnabled)
                .toggleStyle(.switch).controlSize(.small)
                .font(.system(size: 13))
            settingRow("Timer beside the leaf") {
                Picker("Menu bar timer", selection: $preferences.menuBarTimer) {
                    ForEach(MenuBarTimer.allCases, id: \.self) { Text($0.title).tag($0) }
                }.labelsHidden().pickerStyle(.menu)
                    .frame(width: 160)
            }
            .disabled(!preferences.menuBarEnabled)
            Text(preferences.menuBarTimer == .none
                 ? "Only the leaf appears. Visible timers retain their controls in its menu."
                 : "Only visible timers appear. With both visible, a single running timer appears automatically; this choice applies when both or neither run.")
                .font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if preferences.menuBarTimer != .none && preferences.showFlowTimer {
                settingToggle("Show Flow seconds", isOn: $preferences.menuBarShowSeconds)
                    .toggleStyle(.switch).controlSize(.small)
                    .font(.system(size: 13))
                    .disabled(!preferences.menuBarEnabled)
            }
        }
        .disabled(!preferences.canEdit)

        section("Startup", symbol: "power") {
            settingToggle("Start on login", isOn: Binding(get: { loginItem.isEnabled }, set: { enabled in
                Task { await loginItem.setEnabled(enabled) }
            }))
            .toggleStyle(.switch).controlSize(.small).font(.system(size: 13))
            .disabled(loginItem.isChanging)
            if loginItem.status == .requiresApproval {
                helper("Allow Keep in System Settings → General → Login Items to finish enabling this.")
            } else if loginItem.status == .notFound {
                helper("Keep couldn’t be found. Move the app to Applications and try again.")
            }
            if let error = loginItem.errorMessage { helper(error) }
            if loginItem.status == .requiresApproval || loginItem.errorMessage != nil {
                Button("Open Login Items…") { loginItem.openSettings() }
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var updates: some View {
        section("Updates", symbol: "arrow.triangle.2.circlepath") {
            settingRow("Keep \(updater.configuration.version) (\(updater.configuration.build))") {
                if updater.restartGate.isPending {
                    Button("Restart to update…") { updater.requestRestart() }
                        .buttonStyle(KeepButtonStyle(emphasis: .primary))
                } else if !updater.isStarted, updater.status == .failed {
                    Button("Retry") { updater.start() }
                } else {
                    Button("Check for Updates…") { updater.checkForUpdates() }
                        .disabled(!updater.isStarted || !updater.canCheckForUpdates)
                }
            }
            settingToggle("Check for updates automatically", isOn: Binding(
                get: { updater.automaticallyChecksForUpdates },
                set: { updater.setAutomaticallyChecksForUpdates($0) }
            ))
            .toggleStyle(.switch).controlSize(.small).font(.system(size: 13))
            .disabled(!updater.isStarted)
            if updater.status != .idle || updater.restartGate.isPending || !updater.configuration.isValid || updater.configuration.isDevelopmentBuild {
                helper(updater.statusText)
            }
            if let date = updater.lastChecked {
                helper("Last checked \(date.formatted(date: .abbreviated, time: .shortened))")
            }
        }
    }

    private var glassSettings: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Glassiness").font(.system(size: 13, weight: .medium))
                Spacer()
                Text("\(Int((preferences.glassiness * 100).rounded()))%")
                    .font(.system(size: 12)).monospacedDigit().foregroundStyle(KeepTheme.Focus.secondary)
            }
            Slider(value: $preferences.glassiness, in: 0...1)
                .tint(KeepTheme.Focus.pine)
                .frame(height: 22)
                .accessibilityLabel("Glassiness")
                .accessibilityValue("\(Int((preferences.glassiness * 100).rounded())) percent")
            HStack {
                Text("Solid paper")
                Spacer()
                Text("Clear glass")
            }.font(.system(size: 11)).foregroundStyle(KeepTheme.Focus.secondary)
            MusicPlayerCard(player: player, preferences: preferences, wallpapers: wallpapers, wallpaperIsActive: isVisible)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Music card preview")
        }
    }

    private var appearanceChoices: some View {
        HStack(spacing: 12) {
            ForEach(AppAppearance.allCases) { choice in
                Button { preferences.appearance = choice } label: {
                    VStack(spacing: 8) {
                        ThemeThumbnail(choice: choice)
                        Text(choice.title).font(.system(size: 13, weight: .medium))
                            .overlay(alignment: .leading) {
                                if preferences.appearance == choice {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(KeepTheme.Focus.pine).offset(x: -20)
                                }
                            }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice.title)
                .accessibilityAddTraits(preferences.appearance == choice ? .isSelected : [])
            }
        }
    }

    private func section<Content: View>(_ title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbol).font(.system(size: 17, weight: .semibold))
            content()
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background { WorkspaceGlass(radius: 16, emphasized: true) }
    }
    private func settingRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                Text(title).font(.system(size: 13, weight: .medium))
                Spacer(minLength: 8)
                content().fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.system(size: 13, weight: .medium))
                content().frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }
    private func settingToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private func helper(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(KeepTheme.Focus.secondary).fixedSize(horizontal: false, vertical: true)
    }
    private func select(_ channel: MusicChannel, autoplay: Bool) {
        preferences.selectChannel(channel)
        if player.selectedChannel?.id == channel.id {
            if autoplay && !player.wantsPlayback { player.togglePlayback() }
        } else { player.selectChannel(channel, autoplay: autoplay) }
    }
    private func addChannel() {
        guard preferences.canEdit, !addingChannel, !channelURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let text = channelURL
        channelError = nil; addingChannel = true
        channelRequest?.cancel()
        channelRequest = Task {
            defer { addingChannel = false }
            do {
                let channel = try await AudiusClient().resolveChannel(text)
                try Task.checkCancellation()
                preferences.saveChannel(channel)
                if channelURL == text { channelURL = "" }
            } catch {
                guard !Task.isCancelled else { return }
                channelError = (error as? ChannelFailure)?.message ?? (error as? MusicFailure)?.message
                    ?? "The channel couldn’t be loaded. Check your connection and try again."
            }
        }
    }
}

#Preview("Settings") {
    SettingsView(preferences: AppPreferences(), player: MusicPlayerModel(), wallpapers: WallpaperLibrary())
        .frame(width: 1000, height: 856).background(KeepTheme.Focus.canvas)
}
