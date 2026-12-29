import AppKit
import SwiftUI

/// Native offscreen views with isolated data. Never touches live archives.
@main enum WallpaperPresentationChecks {
    static func main() async throws {
        _ = NSApplication.shared
        let output = URL(fileURLWithPath: "/tmp/keep-wallpaper-controls-renders")
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let preferences = AppPreferences(); preferences.wallpaperSource = .folder
        preferences.wallpaperIntervalChoice = .custom; preferences.customRotationMinutes = 750
        let wallpapers = WallpaperLibrary()
        let folder = try makeWallpaperFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        wallpapers.chooseFolder(folder, preferences: preferences)
        try await settle(wallpapers)
        preferences.menuBarTimer = .flow
        let tasks = DailyTaskStore()
        let day = TaskDay.id(for: .now, calendar: tasks.calendar)
        for index in 0..<12 { _ = tasks.add("A longer task to check the compact panel layout \(index)", on: day) }
        let workspace = WorkspaceModel()
        let project = try workspace.createProject(name: "German", accent: .olive)
        workspace.selectProject(project)
        workspace.startTask("hören", timers: .both)
        workspace.startTask("lesen", timers: .both)
        workspace.stopBothTimers()
        let editor = FocusTaskEditor(); editor.begin(in: workspace)
        for appearance in [AppAppearance.light, .dark] {
            preferences.appearance = appearance
            preferences.menuBarShowSeconds = appearance == .light
            let capture = SnapshotCapture(workspace: workspace, tasks: tasks, habits: HabitStore(), preferences: preferences)
            for page in SettingsPage.allCases {
                try await render(SettingsView(preferences: preferences, wallpapers: wallpapers,
                                              exportCapture: capture, isVisible: false, page: page)
                    .background(KeepTheme.Focus.canvas).keepAppearance(appearance),
                    size: NSSize(width: 680, height: 606),
                    url: output.appendingPathComponent("page-\(page.rawValue)-\(appearance.rawValue).png"))
            }
            for (name, size) in [("default", NSSize(width: 1000, height: 900)), ("narrow", NSSize(width: 680, height: 650)), ("wide", NSSize(width: 1710, height: 1080))] {
                try await render(AppShellView(initialTab: .settings, preferences: preferences, wallpapers: wallpapers),
                                 size: size, url: output.appendingPathComponent("settings-shell-\(name)-\(appearance.rawValue).png"))
                try await render(settingsSection(preferences: preferences, wallpapers: wallpapers)
                    .keepAppearance(appearance), size: size,
                                 url: output.appendingPathComponent("settings-full-\(name)-\(appearance.rawValue).png"))
            }
            for (name, size) in [("default", NSSize(width: 1000, height: 900)), ("narrow", NSSize(width: 680, height: 650))] {
                try await render(AppShellView(initialTab: .focus, workspace: workspace, tasks: tasks, preferences: preferences, wallpapers: wallpapers),
                                 size: size, url: output.appendingPathComponent("focus-\(name)-\(appearance.rawValue).png"))
                try await render(ZenModeView(workspace: workspace, preferences: preferences, wallpapers: wallpapers, onExit: {}),
                                 size: size, url: output.appendingPathComponent("zen-\(name)-\(appearance.rawValue).png"))
            }
            try await render(KeepOptionList(label: "Wallpaper interval", options: WallpaperIntervalChoice.all, selection: .custom, title: { $0.title }, onSelect: { _ in })
                .keepAppearance(appearance), size: NSSize(width: 260, height: 296), url: output.appendingPathComponent("interval-list-\(appearance.rawValue).png"))
            try await render(HabitCreationDialog(store: HabitStore(), goal: .amount(target: 20, unit: .minutes)).keepAppearance(appearance),
                             size: NSSize(width: 460, height: 720), url: output.appendingPathComponent("habit-choices-\(appearance.rawValue).png"))
            editor.text = "A completely new task"
            try await render(MenuBarTargetPicker(editor: editor, workspace: workspace, isVisible: false,
                onBack: {}, onSubmit: { editor.commit(to: workspace) }, onSelectProject: { _ in }, onSelectTask: { _ in })
                .background(KeepTheme.paper).keepAppearance(appearance), size: NSSize(width: 380, height: 680),
                url: output.appendingPathComponent("name-only-menu-\(appearance.rawValue).png"))
            preferences.wallpaperRotationTrigger = .never
            try await render(settingsSection(preferences: preferences, wallpapers: wallpapers)
                .keepAppearance(appearance), size: NSSize(width: 680, height: 900),
                url: output.appendingPathComponent("never-settings-\(appearance.rawValue).png"))
            try await render(SettingsView(preferences: preferences, wallpapers: wallpapers, isVisible: false)
                .padding(24).background(KeepTheme.paper).keepAppearance(appearance),
                size: NSSize(width: 680, height: 2600), url: output.appendingPathComponent("all-settings-\(appearance.rawValue).png"))
            try await render(MenuBarWorkspaceView(workspace: workspace, tasks: tasks,
                preferences: preferences), size: NSSize(width: 380, height: 680),
                url: output.appendingPathComponent("menu-\(appearance.rawValue).png"))
            preferences.wallpaperIntervalChoice = .custom
        }
        let forest = AppPreferences()
        try await render(AppShellView(initialTab: .settings, preferences: forest),
                         size: NSSize(width: 1000, height: 900), url: output.appendingPathComponent("settings-forest.png"))
        workspace.shutdown()
        wallpapers.shutdown()
        print("Rendered native wallpaper/settings/menu/choice layouts in \(output.path)")
    }
    static func settle(_ wallpapers: WallpaperLibrary) async throws {
        for _ in 0..<300 {
            if !wallpapers.isLoading { return }
            try await Task.sleep(for: .milliseconds(20))
        }
        preconditionFailure("Fixture wallpapers did not settle")
    }

    static func makeWallpaperFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("keep-menu-wallpapers-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for index in 0..<2 {
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: 128, height: 64, bitsPerComponent: 8, bytesPerRow: 512,
                                          space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                throw CocoaError(.coderInvalidValue)
            }
            context.setFillColor(red: index == 0 ? 0.9 : 0.1, green: 0.45, blue: index == 0 ? 0.2 : 0.8, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 128, height: 64))
            context.setFillColor(red: 0.2, green: 0.65, blue: 0.3, alpha: 1)
            context.fill(CGRect(x: 48, y: 0, width: 32, height: 64))
            guard let image = context.makeImage() else { throw CocoaError(.coderInvalidValue) }
            try ArtworkWash.png(image).write(to: folder.appendingPathComponent("\(index).png"))
        }
        return folder
    }

    static func settingsSection(preferences: AppPreferences, wallpapers: WallpaperLibrary) -> some View {
        SettingsView(preferences: preferences, wallpapers: wallpapers, isVisible: false)
            .background(KeepTheme.paper)
    }
    static func render<V: View>(_ root: V, size: NSSize, url: URL) async throws {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let view = NSHostingView(rootView: root.frame(width: size.width, height: size.height).clipped()); window.contentView = view; view.frame = NSRect(origin: .zero, size: size)
        window.setContentSize(size)
        try await Task.sleep(for: .milliseconds(350))
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw CocoaError(.coderInvalidValue) }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.coderInvalidValue) }
        try png.write(to: url); window.close()
    }
}
