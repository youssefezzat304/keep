import AppKit
import SwiftUI

/// App-owned so the status item keeps working after the last workspace closes.
@MainActor
final class MenuBarController: NSObject {
    private var item: NSStatusItem?
    private let popover = NSPopover()
    private var lastReadout: MenuBarLabel.Readout?

    func install(workspace: WorkspaceModel, tasks: DailyTaskStore, preferences: AppPreferences,
                 openWindow: OpenWindowAction, sounds: TimerSoundPlayer? = nil, gate: BackupRestoreGate? = nil) {
        guard popover.contentViewController == nil else { return }
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView:
            MenuContent(workspace: workspace, tasks: tasks, preferences: preferences, gate: gate) { [weak self] in
                self?.popover.performClose(nil)
                NSApp.activate()
                if let window = NSApp.windows.first(where: { $0.title == "Keep" && $0.styleMask.contains(.titled) }) {
                    window.makeKeyAndOrderFront(nil)
                } else {
                    openWindow(id: "workspace")
                }
            }.environment(sounds)
        )
        popover.contentSize = MenuBarWorkspaceView.panelSize
        observe(workspace, preferences)
    }

    private func observe(_ workspace: WorkspaceModel, _ preferences: AppPreferences) {
        withObservationTracking {
            guard preferences.menuBarEnabled else {
                popover.performClose(nil)
                if let item { NSStatusBar.system.removeStatusItem(item) }
                item = nil
                lastReadout = nil
                return
            }
            let appearance: NSAppearance? = switch preferences.appearance {
            case .light: NSAppearance(named: .aqua)
            case .dark: NSAppearance(named: .darkAqua)
            case .system: nil
            }
            if popover.appearance != appearance { popover.appearance = appearance }
            if item == nil {
                item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                item?.button?.target = self
                item?.button?.action = #selector(toggle)
                item?.button?.setAccessibilityLabel("Keep")
            }
            let readout = MenuBarLabel(workspace: workspace, timer: preferences.menuBarTimer,
                showFlowSeconds: preferences.menuBarShowSeconds, showPomodoroProgress: preferences.showPomodoroProgress,
                showPomodoroTimer: preferences.showPomodoroTimer, showFlowTimer: preferences.showFlowTimer).readout
            guard readout != lastReadout, let button = item?.button else { return }
            lastReadout = readout
            button.image = MenuBarLabel.renderImage(text: readout.text, progress: readout.progress)
            button.title = button.image == nil ? readout.text ?? "Keep" : ""
            button.setAccessibilityValue(readout.accessibilityValue)
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.observe(workspace, preferences) }
        }
    }

    @objc private func toggle() {
        guard let button = item?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            // Let the status click and activation settle before the transient popover
            // starts watching for outside clicks.
            if !NSApp.isActive { NSApp.activate() }
            DispatchQueue.main.async { [weak self, weak button] in
                guard let self, let button, button === self.item?.button else { return }
                self.popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                self.popover.contentViewController?.view.window?.makeKeyAndOrderFront(nil)
            }
        }
    }
}

private struct MenuContent: View {
    let workspace: WorkspaceModel
    let tasks: DailyTaskStore
    let preferences: AppPreferences
    let gate: BackupRestoreGate?
    let onOpen: () -> Void

    var body: some View {
        MenuBarWorkspaceView(workspace: workspace, tasks: tasks, preferences: preferences, onOpen: onOpen)
            .id(gate?.generation)
            .disabled(gate?.isLocked == true)
    }
}
