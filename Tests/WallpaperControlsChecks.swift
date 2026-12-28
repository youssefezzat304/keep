import AppKit
import SwiftUI

@main enum WallpaperControlsChecks {
    static var checks = 0
    static func expect(_ condition: Bool, _ message: String) {
        checks += 1; precondition(condition, message)
    }
    static func settle(_ library: WallpaperLibrary) async throws {
        for _ in 0..<300 {
            if !library.isLoading { return }
            try await Task.sleep(for: .milliseconds(20))
        }
        preconditionFailure("Wallpaper did not settle")
    }
    static func main() async throws {
        _ = NSApplication.shared
        let suite = "keep.wallpaper-controls.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { throw CocoaError(.coderInvalidValue) }
        defer { defaults.removePersistentDomain(forName: suite) }
        let persistence = SettingsPersistence(defaults: defaults)
        let preferences = AppPreferences(persistence: persistence)
        expect(SettingsArchive.rotationIntervals == [30, 60, 300, 900, 3600, 18000, 43200, 86400], "Keep old intervals and add all requested hours")
        expect(preferences.wallpaperRotationTrigger == .interval && preferences.automaticallyRotate, "Legacy behavior remains timed and looping")
        expect(WallpaperIntervalChoice.customMinutes(hours: "12", minutes: "30") == 750, "Parse custom hours/minutes")
        expect(WallpaperIntervalChoice.customMinutes(hours: "999", minutes: "59") == 59999, "Bound maximum without overflow")
        for (hours, minutes) in [("0", "0"), ("1", "60"), ("-1", "30"), ("x", "1"), ("1000", "0"), ("99999999999999999999", "0")] {
            expect(WallpaperIntervalChoice.customMinutes(hours: hours, minutes: minutes) == nil, "Reject invalid or incomplete interval")
        }
        preferences.rotationSeconds = 86400
        expect(preferences.wallpaperIntervalChoice == .preset(86400), "Save 24-hour preset")
        preferences.wallpaperIntervalChoice = .custom
        preferences.customRotationMinutes = 750
        preferences.wallpaperRotationTrigger = .song
        let reopened = AppPreferences(persistence: persistence)
        expect(reopened.wallpaperIntervalChoice == .custom && reopened.customRotationMinutes == 750 && reopened.snapshot.effectiveRotationSeconds == 45000 && reopened.wallpaperRotationTrigger == .song, "Custom selection, duration and song trigger survive reload")
        preferences.wallpaperRotationTrigger = .never
        let never = AppPreferences(persistence: persistence)
        expect(never.wallpaperRotationTrigger == .never && !never.snapshot.wallpaperConfiguration.automatic, "Never persists using the existing automatic rotation flag")
        expect(never.customRotationMinutes == 750, "Never preserves the previous custom duration")
        preferences.wallpaperIntervalChoice = .custom
        expect(preferences.automaticallyRotate && preferences.customRotationMinutes == 750 && preferences.wallpaperRotationTrigger == .interval, "Choosing custom resumes timed rotation with the remembered duration")
        preferences.wallpaperRotationTrigger = .never
        preferences.wallpaperRotationTrigger = .song
        expect(preferences.automaticallyRotate, "Choosing song rotation explicitly leaves Never")
        preferences.customRotationMinutes = 0
        expect(preferences.customRotationMinutes == 750, "Invalid writes preserve saved preference")
        preferences.rotationSeconds = 18000
        expect(preferences.customRotationMinutes == nil && preferences.snapshot.effectiveRotationSeconds == 18000, "Preset clears custom mode")
        var legacy = try JSONSerialization.jsonObject(with: JSONEncoder().encode(SettingsArchive())) as? [String: Any] ?? [:]
        legacy.removeValue(forKey: "customRotationMinutes"); legacy.removeValue(forKey: "wallpaperRotationTrigger")
        legacy["loopWallpapers"] = false
        defaults.set(try JSONSerialization.data(withJSONObject: legacy), forKey: persistence.key)
        let old = AppPreferences(persistence: persistence)
        expect(old.canEdit && old.wallpaperIntervalChoice == .preset(60) && old.wallpaperRotationTrigger == .interval, "Older archives use previous defaults")
        legacy["automaticallyRotate"] = false
        defaults.set(try JSONSerialization.data(withJSONObject: legacy), forKey: persistence.key)
        let previouslyDisabled = AppPreferences(persistence: persistence)
        expect(previouslyDisabled.wallpaperRotationTrigger == .never && previouslyDisabled.wallpaperIntervalChoice == .preset(60), "Legacy disabled rotation selects Never while retaining its timed interval")
        legacy["customRotationMinutes"] = -1
        let corrupt = try JSONSerialization.data(withJSONObject: legacy)
        defaults.set(corrupt, forKey: persistence.key)
        let blocked = AppPreferences(persistence: persistence); blocked.customRotationMinutes = 60
        expect(!blocked.canEdit && defaults.data(forKey: persistence.key) == corrupt, "Corrupt preference bytes remain protected")

        var cycle = WallpaperCycle(); cycle.reset(count: 3, shuffled: false)
        expect(cycle.retreat() == 2 && cycle.advance(shuffled: false) == 0, "Previous wraps, and next reverses it")
        expect(cycle.advance(shuffled: false) == 1 && cycle.retreat() == 0, "Previous follows the current order")
        cycle.reset(count: 0, shuffled: true)
        expect(cycle.retreat() == nil, "Empty folder cannot go backwards")
        cycle.reset(count: 6, shuffled: true)
        let initial = cycle.current
        _ = cycle.advance(shuffled: true)
        expect(cycle.retreat() == initial, "Previous reverses a shuffled step")

        let root = FileManager.default.temporaryDirectory.appendingPathComponent("keep-wallpapers-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        for index in 0..<3 {
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 32,
                                          space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw CocoaError(.coderInvalidValue) }
            context.setFillColor(red: index == 0 ? 1 : 0, green: index == 1 ? 1 : 0, blue: index == 2 ? 1 : 0, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
            guard let image = context.makeImage() else { throw CocoaError(.coderInvalidValue) }
            try ArtworkWash.png(image).write(to: root.appendingPathComponent("\(index).png"))
        }
        let settings = AppPreferences(); settings.automaticallyRotate = false
        let library = WallpaperLibrary(); library.chooseFolder(root, preferences: settings)
        try await settle(library)
        let first = library.image?.tiffRepresentation
        library.next(); try await settle(library)
        let second = library.image?.tiffRepresentation
        expect(first != second && second != nil, "Next selects another wallpaper")
        settings.rotationSeconds = 43200
        library.configure(settings.snapshot.wallpaperConfiguration, preferences: settings)
        expect(!library.isLoading && library.image?.tiffRepresentation == second, "Changing timing retains the current wallpaper without decoding again")
        library.previous(); try await settle(library)
        expect(library.image?.tiffRepresentation == first, "Previous restores the preceding wallpaper")
        settings.wallpaperRotationTrigger = .song; settings.automaticallyRotate = true
        library.configure(settings.snapshot.wallpaperConfiguration, preferences: settings)
        library.songChanged(trackID: "one")
        expect(!library.isLoading && library.image?.tiffRepresentation == first, "First track establishes baseline without jumping")
        library.songChanged(trackID: "two"); try await settle(library)
        expect(library.image?.tiffRepresentation == second, "A different song advances once")
        expect(settings.snapshot.selectedWallpaperName == "1.png", "Song rotation remembers the displayed wallpaper")
        library.songChanged(trackID: nil)
        library.songChanged(trackID: "two")
        expect(!library.isLoading && library.image?.tiffRepresentation == second, "Nil reads and repeated identity never double-advance")
        library.songChanged(trackID: "three"); try await settle(library)
        expect(library.image?.tiffRepresentation != second, "Subsequent Audius song changes keep advancing")
        let third = library.image?.tiffRepresentation
        library.songChanged(trackID: "four"); try await settle(library)
        expect(library.image?.tiffRepresentation == first, "Song rotation wraps automatically at the final wallpaper")
        library.previous(); try await settle(library)
        expect(library.image?.tiffRepresentation == third, "Manual Previous wraps back to the final wallpaper")
        settings.wallpaperRotationTrigger = .never; library.configure(settings.snapshot.wallpaperConfiguration, preferences: settings)
        library.songChanged(trackID: "five")
        expect(!library.isLoading && library.image?.tiffRepresentation == third, "Never suppresses song rotation")
        settings.automaticallyRotate = true; settings.wallpaperRotationTrigger = .interval
        var fast = settings.snapshot.wallpaperConfiguration
        fast = WallpaperConfiguration(source: fast.source, bookmark: fast.bookmark, order: fast.order, seconds: 1, automatic: true)
        library.configure(fast, preferences: settings)
        try await Task.sleep(for: .milliseconds(1200)); try await settle(library)
        expect(library.image?.tiffRepresentation != third, "Timed rotation still advances through its single task")
        expect(settings.snapshot.selectedWallpaperName == "0.png", "Timed rotation remembers the displayed wallpaper")
        let beforeNever = library.image?.tiffRepresentation
        settings.wallpaperRotationTrigger = .never
        library.configure(settings.snapshot.wallpaperConfiguration, preferences: settings)
        expect(!library.isLoading && library.image?.tiffRepresentation == beforeNever, "Never retains the selected wallpaper without decoding again")
        try await Task.sleep(for: .milliseconds(1200))
        expect(library.image?.tiffRepresentation == beforeNever, "Never cancels the pending timed change")
        library.next(); try await settle(library)
        expect(library.image?.tiffRepresentation != beforeNever, "Manual Next remains available with Never")
        library.shutdown()
        try await persistenceChecks(root: root, persistence: persistence)
        try shortcutChecks()
        print("Passed \(checks) wallpaper control checks")
    }

    static func persistenceChecks(root: URL, persistence: SettingsPersistence) async throws {
        // Replace the intentionally invalid archive used by the migration checks above.
        try persistence.save(SettingsArchive())
        let settings = AppPreferences(persistence: persistence)
        settings.wallpaperRotationTrigger = .never
        let library = WallpaperLibrary()
        library.chooseFolder(root, preferences: settings)
        try await settle(library)
        library.next(); try await settle(library)
        let selected = library.image?.tiffRepresentation
        expect(settings.snapshot.selectedWallpaperName == "1.png", "Successful manual selection saves its filename")
        library.shutdown()

        let reopened = AppPreferences(persistence: persistence)
        let restored = WallpaperLibrary()
        restored.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        try await settle(restored)
        expect(restored.image?.tiffRepresentation == selected, "Relaunch restores the last displayed image")
        restored.next(); try await settle(restored)
        expect(reopened.snapshot.selectedWallpaperName == "2.png", "Restored cycle continues from the selected file")
        reopened.wallpaperOrder = .shuffle
        restored.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        let shuffledSelection = restored.image?.tiffRepresentation
        restored.shutdown()
        let shuffled = WallpaperLibrary()
        shuffled.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        try await settle(shuffled)
        expect(shuffled.image?.tiffRepresentation == shuffledSelection, "Shuffle restores the selected file instead of drawing a new first file")
        reopened.wallpaperSource = .forest
        shuffled.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        reopened.wallpaperSource = .folder
        shuffled.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        try await settle(shuffled)
        expect(shuffled.image?.tiffRepresentation == shuffledSelection, "Returning from another source retains the folder selection")
        shuffled.shutdown()

        reopened.wallpaperOrder = .sequential
        try FileManager.default.removeItem(at: root.appendingPathComponent("2.png"))
        let missing = WallpaperLibrary()
        missing.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        try await settle(missing)
        expect(missing.image != nil && missing.error == nil && reopened.snapshot.selectedWallpaperName == "0.png", "Missing selection falls back and saves the actual displayed file")
        missing.shutdown()
        try Data([0, 1]).write(to: root.appendingPathComponent("0.png"))
        let corrupt = WallpaperLibrary()
        corrupt.configure(reopened.snapshot.wallpaperConfiguration, preferences: reopened)
        try await settle(corrupt)
        expect(corrupt.image != nil && corrupt.error == nil && reopened.snapshot.selectedWallpaperName == "1.png", "Unreadable selection skips to a readable file and saves it")
        corrupt.shutdown()
        let other = root.appendingPathComponent("other", isDirectory: true)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: root.appendingPathComponent("1.png"), to: other.appendingPathComponent("other.png"))
        let changed = WallpaperLibrary()
        changed.chooseFolder(other, preferences: reopened)
        expect(reopened.snapshot.selectedWallpaperName == nil, "Choosing another folder clears the former selection")
        try await settle(changed)
        expect(reopened.snapshot.selectedWallpaperName == "other.png", "New folder remembers its own selected file")
        changed.shutdown()
        reopened.clearFolder()
        expect(reopened.snapshot.selectedWallpaperName == nil, "Removing folder access clears its selection")
    }

    static func shortcutChecks() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 120), styleMask: .titled, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let other = NSWindow(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
        other.isReleasedWhenClosed = false
        defer { window.close(); other.close() }
        let view = WallpaperShortcutView(); window.contentView = view
        var moves: [Int] = []; view.onMove = { moves.append($0) }
        func key(_ code: UInt16, modifiers: NSEvent.ModifierFlags = [], repeatKey: Bool = false, target: NSWindow? = nil) throws -> NSEvent {
            guard let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
                windowNumber: (target ?? window).windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
                isARepeat: repeatKey, keyCode: code) else { throw CocoaError(.coderInvalidValue) }
            return event
        }
        let left = try key(123, modifiers: [.command, .option]), right = try key(124, modifiers: [.command, .option])
        expect(view.handle(right) != nil, "Inactive workspace leaves wallpaper shortcuts alone")
        view.enabled = true
        expect(view.handle(left) == nil && view.handle(right) == nil && moves == [-1, 1], "Command-Option-Left/Right route previous/next")
        expect(view.handle(try key(124, modifiers: .command)) != nil, "Command arrows retain native text navigation")
        expect(view.handle(try key(124, modifiers: [.command, .option], repeatKey: true)) == nil && moves == [-1, 1], "Held arrows are consumed silently without flooding image loads")
        expect(view.handle(try key(124, modifiers: [.command, .option], target: other)) != nil, "Other windows keep independent shortcut scope")
        expect(view.handle(try key(125)) != nil, "Up/down remain available for scrolling")
        let editor = NSTextView(); view.addSubview(editor); window.makeFirstResponder(editor)
        expect(view.handle(try key(123)) != nil, "Text editing retains unmodified arrows")
        expect(view.handle(try key(123, modifiers: .command)) != nil, "Text editing retains start/end-of-line navigation")
        expect(view.handle(left) == nil && moves.last == -1, "Modified wallpaper shortcuts work with a focused text editor")
        let slider = NSSlider(); view.addSubview(slider); window.makeFirstResponder(slider)
        expect(view.handle(try key(124)) != nil, "Sliders retain unmodified arrows")
        expect(view.handle(right) == nil && moves.last == 1, "Modified wallpaper shortcuts also work with a focused slider")
        for modifiers: NSEvent.ModifierFlags in [[], .option, .control, [.command, .option, .shift], [.command, .option, .control]] {
            expect(view.handle(try key(124, modifiers: modifiers)) != nil, "Other modifier combinations retain native behavior")
        }
        let sheet = NSWindow(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
        sheet.isReleasedWhenClosed = false
        window.beginSheet(sheet)
        expect(view.handle(left) != nil, "Sheets suspend wallpaper shortcuts")
        window.endSheet(sheet); sheet.orderOut(nil); sheet.close()
        window.makeFirstResponder(nil)
        expect(view.filterEvent(right) == nil, "Native callback preserves consumption instead of restoring the event through optional coalescing")
        NSApplication.shared.sendEvent(right)
        expect(moves == [-1, 1, -1, 1, 1, 1], "Installed native monitor dispatches the shortcut")
        view.enabled = false
        expect(view.handle(right) != nil, "Hidden tabs disable shortcuts immediately")
        expect(view.filterEvent(right) === right, "Native callback preserves unhandled events")
        view.detach(); window.contentView = nil
    }
}
