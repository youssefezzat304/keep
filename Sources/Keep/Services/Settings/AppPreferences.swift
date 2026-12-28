import Foundation
import Observation
import SwiftUI

nonisolated enum AppAppearance: String, Codable, CaseIterable, Identifiable {
    case light, dark, system
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var colorScheme: ColorScheme? {
        switch self { case .light: .light; case .dark: .dark; case .system: nil }
    }
}

nonisolated enum WallpaperSource: String, Codable, CaseIterable, Identifiable {
    // Preserve the stored value in existing preferences and backups.
    case forest = "cozy", folder, audius
    var id: String { rawValue }
    var title: String {
        switch self { case .forest: "Forest"; case .folder: "My folder"; case .audius: "Track artwork" }
    }
}

nonisolated enum WallpaperOrder: String, Codable, CaseIterable, Identifiable {
    case sequential, shuffle
    var id: String { rawValue }
    var title: String { self == .sequential ? "In order" : "Shuffle" }
}

nonisolated enum WallpaperRotationTrigger: String, Codable, CaseIterable {
    case interval, song, never
    var title: String {
        switch self {
        case .interval: "On a timer"
        case .song: "With each song"
        case .never: "Never"
        }
    }
}

enum WallpaperIntervalChoice: Hashable {
    case preset(Int), custom
    static var all: [Self] { SettingsArchive.rotationIntervals.map { .preset($0) } + [.custom] }
    var title: String {
        switch self {
        case .custom: "Custom"
        case .preset(let seconds):
            seconds < 60 ? "30 seconds" : seconds < 3600 ? "\(seconds / 60) minute\(seconds == 60 ? "" : "s")" : "\(seconds / 3600) hour\(seconds == 3600 ? "" : "s")"
        }
    }
    static func customMinutes(hours: String, minutes: String) -> Int? {
        guard let hours = Int(hours), let minutes = Int(minutes), (0...999).contains(hours),
              (0...59).contains(minutes), hours * 60 + minutes > 0 else { return nil }
        return hours * 60 + minutes
    }
}

// Retain the archive field while migrating the retired Liquid Glass selection to frosted.
nonisolated enum MusicGlassStyle: String, Codable {
    case frosted

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        switch try container.decode(String.self) {
        case "frosted", "liquid": self = .frosted
        default:
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown music card material")
        }
    }
}

nonisolated enum MenuBarTimer: String, Codable, CaseIterable, Identifiable {
    case pomodoro, flow, none
    var id: String { rawValue }
    var title: String {
        switch self { case .pomodoro: "Pomodoro"; case .flow: "Flow"; case .none: "Icon only" }
    }
}

nonisolated struct SettingsArchive: Codable, Equatable {
    var dashboardPage: DashboardPage?
    var appearance: AppAppearance = .light
    var wallpaperSource: WallpaperSource = .forest
    var folderBookmark: Data?
    var folderName: String?
    var selectedWallpaperName: String?
    var wallpaperOrder: WallpaperOrder = .sequential
    var rotationSeconds: Int = 60
    var automaticallyRotate = true
    var glassStyle: MusicGlassStyle = .frosted
    var glassiness: Double = 0.45
    var channels: [MusicChannel] = []
    var selectedChannelID: String?
    // Optional additions preserve archives written before volume preferences existed.
    var musicVolume: Double?
    // Missing menu-bar fields in older archives use the current defaults.
    var menuBarEnabled: Bool?
    var menuBarTimer: MenuBarTimer?
    var menuBarShowSeconds: Bool?
    var weeklyFocusGoalMinutes: Int?
    var wallpaperRotationTrigger: WallpaperRotationTrigger?
    var customRotationMinutes: Int?
    var showPomodoroTimer: Bool?
    var showPomodoroProgress: Bool?
    var showFlowTimer: Bool?
    var timerSoundsEnabled: Bool?
    var flowReminderMinutes: Int?
    var notchFlowTimer: Bool?
    var notchPomodoroTimer: Bool?
    var notchPomodoroCompletion: Bool?
    var blurPomodoroBreaks: Bool?
    var repeatPomodoroSound: Bool?
    var pomodoroSoundRepeatMode: PomodoroSoundRepeatMode?
    var pomodoroSoundRepeatCount: Int?

    static let rotationIntervals = [30, 60, 300, 900, 3600, 18000, 43200, 86400]
    var effectiveRotationSeconds: Int { customRotationMinutes.map { $0 * 60 } ?? rotationSeconds }

    var isValid: Bool {
        glassiness.isFinite && (0...1).contains(glassiness)
        && Self.rotationIntervals.contains(rotationSeconds)
        && (customRotationMinutes == nil || customRotationMinutes.map { (1...59999).contains($0) } == true)
        && (folderBookmark == nil) == (folderName == nil)
        && channels.allSatisfy(\.isValid)
        && Set(channels.map(\.id)).count == channels.count
        && (selectedChannelID == nil || channels.contains { $0.id == selectedChannelID })
        && (musicVolume == nil || musicVolume.map { $0.isFinite && (0...1).contains($0) } == true)
        && (weeklyFocusGoalMinutes == nil || weeklyFocusGoalMinutes.map { (1...10080).contains($0) } == true)
        && (pomodoroSoundRepeatCount == nil || pomodoroSoundRepeatCount.map { (2...20).contains($0) } == true)
        && (flowReminderMinutes == nil || flowReminderMinutes.map { FlowReminderSchedule.minuteRange.contains($0) } == true)
    }
}

struct SettingsPersistence {
    let defaults: UserDefaults
    let key: String
    var access: BackupRestoreGate?
    init(defaults: UserDefaults = .standard, key: String = "keep.preferences.v1") {
        self.defaults = defaults
        self.key = key
    }
    func load() throws -> SettingsArchive {
        guard access?.isLocked != true else { throw BackupFailure.restoreLocked }
        guard defaults.object(forKey: key) != nil else { return SettingsArchive() }
        guard let data = defaults.data(forKey: key) else { throw CocoaError(.coderReadCorrupt) }
        let archive = try JSONDecoder().decode(SettingsArchive.self, from: data)
        guard archive.isValid else { throw CocoaError(.coderReadCorrupt) }
        return archive
    }
    func save(_ archive: SettingsArchive) throws {
        guard access?.isLocked != true else { throw BackupFailure.restoreLocked }
        guard archive.isValid else { throw CocoaError(.coderInvalidValue) }
        defaults.set(try JSONEncoder().encode(archive), forKey: key)
    }
}

/// A separate app-owned archive; appearance/music settings never touch recording or task data.
@Observable
final class AppPreferences {
    private(set) var snapshot = SettingsArchive()
    private(set) var persistenceError: String?
    private var loaded = true
    var canEdit: Bool { loaded && persistence?.access?.isLocked != true }
    @ObservationIgnored private let persistence: SettingsPersistence?

    init(persistence: SettingsPersistence? = nil) {
        self.persistence = persistence
        reload()
    }

    var dashboardPage: DashboardPage {
        get { snapshot.dashboardPage ?? .timesheet }
        set { update { $0.dashboardPage = newValue } }
    }
    var appearance: AppAppearance {
        get { snapshot.appearance }
        set { update { $0.appearance = newValue } }
    }
    var wallpaperSource: WallpaperSource {
        get { snapshot.wallpaperSource }
        set { update { $0.wallpaperSource = newValue } }
    }
    var wallpaperOrder: WallpaperOrder {
        get { snapshot.wallpaperOrder }
        set { update { $0.wallpaperOrder = newValue } }
    }
    var rotationSeconds: Int {
        get { snapshot.rotationSeconds }
        set { update { $0.rotationSeconds = newValue; $0.customRotationMinutes = nil } }
    }
    var wallpaperRotationTrigger: WallpaperRotationTrigger {
        get { snapshot.automaticallyRotate ? snapshot.wallpaperRotationTrigger ?? .interval : .never }
        set { update { $0.wallpaperRotationTrigger = newValue; $0.automaticallyRotate = newValue != .never } }
    }
    var customRotationMinutes: Int? {
        get { snapshot.customRotationMinutes }
        set { update { $0.customRotationMinutes = newValue } }
    }
    var wallpaperIntervalChoice: WallpaperIntervalChoice {
        get {
            return snapshot.customRotationMinutes == nil ? .preset(snapshot.rotationSeconds) : .custom
        }
        set {
            update { archive in
                archive.wallpaperRotationTrigger = .interval
                switch newValue {
                case .preset(let seconds):
                    archive.automaticallyRotate = true
                    archive.rotationSeconds = seconds
                    archive.customRotationMinutes = nil
                case .custom:
                    archive.automaticallyRotate = true
                    archive.customRotationMinutes = archive.customRotationMinutes ?? max(1, archive.rotationSeconds / 60)
                }
            }
        }
    }
    var automaticallyRotate: Bool {
        get { snapshot.automaticallyRotate }
        set { update { $0.automaticallyRotate = newValue } }
    }
    var glassiness: Double {
        get { snapshot.glassiness }
        set { update { $0.glassiness = newValue.isFinite ? min(1, max(0, newValue)) : 0.45 } }
    }
    var selectedChannel: MusicChannel? { snapshot.channels.first { $0.id == snapshot.selectedChannelID } }
    var musicVolume: Double {
        get { snapshot.musicVolume ?? 0.5 }
        set { update { $0.musicVolume = newValue.isFinite ? min(1, max(0, newValue)) : 0.5 } }
    }
    var menuBarEnabled: Bool {
        get { snapshot.menuBarEnabled ?? true }
        set { update { $0.menuBarEnabled = newValue } }
    }
    var menuBarTimer: MenuBarTimer {
        get { snapshot.menuBarTimer ?? .pomodoro }
        set { update { $0.menuBarTimer = newValue } }
    }
    var menuBarShowSeconds: Bool {
        get { snapshot.menuBarShowSeconds ?? true }
        set { update { $0.menuBarShowSeconds = newValue } }
    }
    var weeklyFocusGoalMinutes: Int? {
        get { snapshot.weeklyFocusGoalMinutes }
        set { update { $0.weeklyFocusGoalMinutes = newValue } }
    }

    var showPomodoroTimer: Bool {
        get { snapshot.showPomodoroTimer ?? true }
        set { update { $0.showPomodoroTimer = newValue } }
    }
    var showPomodoroProgress: Bool {
        get { snapshot.showPomodoroProgress ?? true }
        set { update { $0.showPomodoroProgress = newValue } }
    }
    var showFlowTimer: Bool {
        get { snapshot.showFlowTimer ?? true }
        set { update { $0.showFlowTimer = newValue } }
    }
    var timerSoundsEnabled: Bool {
        get { snapshot.timerSoundsEnabled ?? true }
        set { update { $0.timerSoundsEnabled = newValue } }
    }
    var notchFlowTimer: Bool {
        get { snapshot.notchFlowTimer ?? false }
        set { update { $0.notchFlowTimer = newValue } }
    }
    var notchPomodoroTimer: Bool {
        get { snapshot.notchPomodoroTimer ?? false }
        set { update { $0.notchPomodoroTimer = newValue } }
    }
    var notchPomodoroCompletion: Bool {
        get { snapshot.notchPomodoroCompletion ?? false }
        set { update { $0.notchPomodoroCompletion = newValue } }
    }
    var blurPomodoroBreaks: Bool {
        get { snapshot.blurPomodoroBreaks ?? false }
        set { update { $0.blurPomodoroBreaks = newValue } }
    }
    var repeatPomodoroSound: Bool {
        get { snapshot.repeatPomodoroSound ?? false }
        set { update { $0.repeatPomodoroSound = newValue } }
    }
    var pomodoroSoundRepeatMode: PomodoroSoundRepeatMode {
        get { snapshot.pomodoroSoundRepeatMode ?? .untilDismissed }
        set { update { $0.pomodoroSoundRepeatMode = newValue } }
    }
    var pomodoroSoundRepeatCount: Int {
        get { snapshot.pomodoroSoundRepeatCount ?? 3 }
        set { guard (2...20).contains(newValue) else { return }; update { $0.pomodoroSoundRepeatCount = newValue } }
    }
    var pomodoroSoundRepetition: SoundRepetition {
        guard repeatPomodoroSound else { return .once }
        return pomodoroSoundRepeatMode == .untilDismissed ? .untilDismissed : .count(pomodoroSoundRepeatCount)
    }
    var flowReminderMinutes: Int? { snapshot.flowReminderMinutes }

    @discardableResult
    func setFlowReminder(minutes: Int?) -> Bool {
        guard canEdit, minutes.map({ FlowReminderSchedule.minuteRange.contains($0) }) ?? true else { return false }
        update { $0.flowReminderMinutes = minutes }
        return true
    }

    func saveChannel(_ channel: MusicChannel) {
        update { archive in
            if let index = archive.channels.firstIndex(where: { $0.id == channel.id }) { archive.channels[index] = channel }
            else { archive.channels.append(channel) }
        }
    }
    func removeChannel(_ channel: MusicChannel) {
        update {
            $0.channels.removeAll { $0.id == channel.id }
            if $0.selectedChannelID == channel.id { $0.selectedChannelID = nil }
        }
    }
    func selectChannel(_ channel: MusicChannel?) { update { $0.selectedChannelID = channel?.id } }
    func setFolder(bookmark: Data, name: String, preservingSelection: Bool = false) {
        update {
            $0.folderBookmark = bookmark; $0.folderName = name; $0.wallpaperSource = .folder
            if !preservingSelection { $0.selectedWallpaperName = nil }
        }
    }
    func rememberWallpaper(named name: String, bookmark: Data?) {
        guard snapshot.wallpaperSource == .folder, snapshot.folderBookmark == bookmark,
              snapshot.selectedWallpaperName != name else { return }
        update { $0.selectedWallpaperName = name }
    }
    func clearFolder() {
        update {
            $0.folderBookmark = nil; $0.folderName = nil; $0.selectedWallpaperName = nil
            if $0.wallpaperSource == .folder { $0.wallpaperSource = .forest }
        }
    }

    func installBackup(_ value: SettingsArchive) {
        snapshot = value; loaded = true; persistenceError = nil
    }

    func retryPersistence() {
        guard persistence?.access?.isLocked != true else { return }
        if canEdit { persist() } else { reload() }
    }
    private func update(_ mutation: (inout SettingsArchive) -> Void) {
        guard canEdit else { return }
        var copy = snapshot
        mutation(&copy)
        guard copy.isValid else { return }
        snapshot = copy
        persist()
    }
    private func reload() {
        do {
            snapshot = try persistence?.load() ?? SettingsArchive()
            loaded = true; persistenceError = nil
        } catch {
            loaded = false
            persistenceError = "Saved settings couldn’t be opened. Retry to keep your preferences safe."
        }
    }
    private func persist() {
        do { try persistence?.save(snapshot); persistenceError = nil }
        catch { persistenceError = "Settings couldn’t be saved. Retry to save your changes." }
    }
}
