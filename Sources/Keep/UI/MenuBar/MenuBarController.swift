import AppKit
import SwiftUI

/// App-owned so the status item keeps working after the last workspace closes.
@MainActor
final class MenuBarController: NSObject {
    private var item: NSStatusItem?
    private var content: MenuContent?
    private var panel: StatusPanel?
    private var outsideClick: Any?
    private var localClick: Any?
    private var lastReadout: MenuBarLabel.Readout?

    func install(workspace: WorkspaceModel, tasks: DailyTaskStore, preferences: AppPreferences,
                 openWindow: OpenWindowAction, sounds: TimerSoundPlayer? = nil, gate: BackupRestoreGate? = nil) {
        guard content == nil else { return }
        content = MenuContent(workspace: workspace, tasks: tasks, preferences: preferences, gate: gate, sounds: sounds) { [weak self] in
            self?.dismiss()
            NSApp.activate()
            if let window = NSApp.windows.first(where: { $0.title == "Keep" && $0.styleMask.contains(.titled) }) {
                window.makeKeyAndOrderFront(nil)
            } else {
                openWindow(id: "workspace")
            }
        }
        observe(workspace, preferences)
    }

    private func observe(_ workspace: WorkspaceModel, _ preferences: AppPreferences) {
        withObservationTracking {
            guard preferences.menuBarEnabled else {
                dismiss()
                if let item { NSStatusBar.system.removeStatusItem(item) }
                item = nil
                lastReadout = nil
                return
            }
            if item == nil {
                item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                if #available(macOS 27, *) {
                    item?.expandedInterfaceDelegate = self
                } else {
                    item?.button?.target = self
                    item?.button?.action = #selector(toggle)
                }
                item?.button?.setAccessibilityLabel("Keep")
            }
            let readout = MenuBarLabel(workspace: workspace, timer: preferences.menuBarTimer,
                showFlowSeconds: preferences.menuBarShowSeconds, showPomodoroProgress: preferences.showPomodoroProgress,
                showPomodoroTimer: preferences.showPomodoroTimer, showFlowTimer: preferences.showFlowTimer).readout
            guard readout != lastReadout, let button = item?.button else { return }
            lastReadout = readout
            button.image = MenuBarLabel.renderImage(text: readout.text, progress: readout.progress, hiddenRecording: readout.hiddenRecording)
            button.title = button.image == nil ? readout.text ?? "Keep" : ""
            button.setAccessibilityValue(readout.accessibilityValue)
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.observe(workspace, preferences) }
        }
    }

    private var buttonFrameOnScreen: NSRect? {
        guard let button = item?.button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    @objc private func toggle() {
        if panel != nil { dismiss() } else { showPanel() }
    }

    private func showPanel() {
        guard panel == nil else { return }
        guard var content, let anchor = buttonFrameOnScreen,
              let screen = item?.button?.window?.screen else {
            dismiss()
            return
        }
        let width = MenuBarWorkspaceView.panelSize.width
        let x = min(max(anchor.midX - width / 2, screen.frame.minX + 6), screen.frame.maxX - width - 6)
        let height = min(MenuBarWorkspaceView.panelSize.height + 12, anchor.minY - screen.frame.minY - 6)
        let frame = NSRect(x: x, y: anchor.minY - height, width: width, height: height)

        // Stay in the clicked Space. Activating Keep here can switch to its workspace
        // and dismiss a transient popover before it ever becomes visible.
        let panel = StatusPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.level = .popUpMenu
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.onCancel = { [weak self] in self?.dismiss() }
        content.height = height - 12
        let shape = StatusShape(tip: anchor.midX - x)
        panel.contentView = NSHostingView(rootView: content
            .frame(width: width, height: height - 12)
            .padding(.top, 12)
            .background { StatusBackdrop(shape: shape).keepAppearance(content.preferences.appearance) }
            .clipShape(shape)
            .overlay { shape.stroke(.white.opacity(0.35), lineWidth: 1).allowsHitTesting(false) })
        self.panel = panel
        panel.orderFrontRegardless()
        panel.makeKey()

        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        outsideClick = NSEvent.addGlobalMonitorForEvents(matching: clicks) { [weak self] _ in
            // The system can report the status item press before its button action fires.
            // Let toggle() handle that click so the panel isn't closed and reopened.
            guard let self, self.buttonFrameOnScreen?.contains(NSEvent.mouseLocation) != true else { return }
            self.dismiss()
        }
        localClick = NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak self] event in
            // Leave settings popovers, sheets and the status button's own toggle alone.
            if let window = event.window, window.level == .normal, window.parent == nil,
               window.sheetParent == nil, window !== self?.item?.button?.window {
                self?.dismiss()
            }
            return event
        }
    }

    private func dismiss() {
        closePanel()
        if #available(macOS 27, *) { item?.expandedInterfaceSession?.cancel() }
    }

    private func closePanel() {
        if let outsideClick { NSEvent.removeMonitor(outsideClick) }
        if let localClick { NSEvent.removeMonitor(localClick) }
        outsideClick = nil
        localClick = nil
        panel?.orderOut(nil)
        panel = nil
    }
}

// Tell AppKit the custom panel is part of menu tracking, including in auto-hidden menu bars.
@available(macOS 27, *)
extension MenuBarController: NSStatusItemExpandedInterfaceDelegate {
    func statusItem(_ statusItem: NSStatusItem, didBegin session: NSStatusItemExpandedInterfaceSession) {
        guard statusItem === item else { session.cancel(); return }
        showPanel()
    }

    func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
        guard statusItem === item else { return }
        closePanel()
    }
}

private final class StatusPanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}

private struct StatusShape: Shape {
    let tip: CGFloat

    func path(in rect: CGRect) -> Path {
        let x = min(max(tip, 36), rect.width - 36)
        var path = Path()
        path.addRoundedRect(in: CGRect(x: 0, y: 12, width: rect.width, height: rect.height - 12),
                            cornerSize: CGSize(width: 20, height: 20))
        var arrow = Path()
        arrow.move(to: CGPoint(x: x - 14, y: 13))
        arrow.addLine(to: CGPoint(x: x - 2, y: 1))
        arrow.addQuadCurve(to: CGPoint(x: x + 2, y: 1), control: CGPoint(x: x, y: -1))
        arrow.addLine(to: CGPoint(x: x + 14, y: 13))
        arrow.closeSubpath()
        return path.union(arrow)
    }
}

private struct StatusBackdrop: View {
    let shape: StatusShape
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        if reduceTransparency || contrast == .increased {
            shape.fill(KeepTheme.Focus.canvas)
        } else {
            // Sample the desktop through the transparent panel, even with no SwiftUI content behind it.
            StatusWindowBlur()
                .overlay {
                    if #available(macOS 26, *) {
                        Color.clear.glassEffect(.clear, in: shape)
                    }
                }
                .allowsHitTesting(false)
        }
    }
}

private struct StatusWindowBlur: NSViewRepresentable {

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = context.environment.colorScheme == .dark ? .hudWindow : .menu
        view.appearance = NSAppearance(named: context.environment.colorScheme == .dark ? .darkAqua : .aqua)
    }
}

private struct MenuContent: View {
    let workspace: WorkspaceModel
    let tasks: DailyTaskStore
    let preferences: AppPreferences
    let gate: BackupRestoreGate?
    var height: CGFloat = MenuBarWorkspaceView.panelSize.height
    let sounds: TimerSoundPlayer?
    let onOpen: () -> Void

    var body: some View {
        MenuBarWorkspaceView(workspace: workspace, tasks: tasks, preferences: preferences, height: height, onOpen: onOpen)
            .environment(sounds)
            .id(gate?.generation)
            .disabled(gate?.isLocked == true)
    }
}
