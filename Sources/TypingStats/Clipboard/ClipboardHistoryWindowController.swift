import AppKit
import SwiftUI

@MainActor
final class ClipboardHistoryWindowController {
    private weak var state: AppState?
    private var window: KeyablePanel?
    private let outsideClick = ToolPanelOutsideClickMonitor()
    private(set) var pinned = false
    private var searching = false
    private var keyInterceptor: ToolPanelKeyInterceptor?
    private var presentationToken = UUID()

    init(state: AppState) {
        self.state = state
    }

    func show() {
        guard let state else { return }
        presentationToken = UUID()

        if window == nil {
            let panel = KeyablePanel(
                contentRect: NSRect(x: 0, y: 0, width: ClipboardPickerConfig.width, height: 324),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isReleasedWhenClosed = false
            panel.colorSpace = .sRGB
            panel.isFloatingPanel = true
            panel.hidesOnDeactivate = false
            panel.level = .popUpMenu
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.contentView = NSHostingView(
                rootView: ClipboardQuickPickerView(
                    close: { [weak self] in self?.close() },
                    setPinned: { [weak self] pinned in
                        self?.pinned = pinned
                        self?.updateMonitors()
                    },
                    searchFocusChanged: { [weak self] focused in
                        self?.searching = focused
                        self?.installKeyMonitor()
                    }
                )
                    .environmentObject(state.clipboardViewModel)
            )
            window = panel
        }

        positionNearCursor()
        updateMonitors()
        bringPanelToFront()
    }

    func close(returnToMenuBarOnly: Bool = true) {
        presentationToken = UUID()
        outsideClick.stop()
        removeKeyMonitor()
        pinned = false
        searching = false
        let closing = window
        window = nil
        closing?.closeToolPanel()
        if returnToMenuBarOnly {
            AppActivation.returnToMenuBarOnly()
        }
    }

    private func updateMonitors() {
        guard let window else { return }
        installKeyMonitor()
        if pinned {
            outsideClick.stop()
        } else {
            outsideClick.start(panel: window, contains: { [weak state] point, size in
                let hasPreview = state?.clipboardViewModel.quickItems.isEmpty == false
                return ClipboardPickerConfig.containsCard(point, size: size, hasPreview: hasPreview)
            }) { [weak self] in
                self?.state?.closeClipboardIfUnpinned()
            }
        }
    }

    private func installKeyMonitor() {
        guard let window else { return }
        removeKeyMonitor()
        var keys: Set<UInt16> = [36, 53, 76, 125, 126]
        if !searching { keys.formUnion([18, 19, 20, 21, 22, 23, 26, 28, 35]) }
        // A pinned picker can stay open while the user types in another app.
        window.localShortcut = nil
        if pinned {
            window.localShortcut = { [weak self] event in
                guard keys.contains(event.keyCode),
                      event.modifierFlags.intersection([.command, .option, .control]).isEmpty else { return false }
                self?.handle(event.keyCode)
                return true
            }
            return
        }
        let interceptor = ToolPanelKeyInterceptor(keyCodes: keys) { [weak self] keyCode in
            self?.handle(keyCode)
        }
        interceptor.start()
        keyInterceptor = interceptor
    }

    private func removeKeyMonitor() {
        keyInterceptor?.stop()
        keyInterceptor = nil
    }

    private func handle(_ keyCode: UInt16) {
        guard let state else { return }
        let model = state.clipboardViewModel
        switch keyCode {
        case 53:
            close()
        case 125:
            model.select(at: model.selectionIndex + 1)
        case 126:
            model.select(at: model.selectionIndex - 1)
        case 36, 76:
            model.pasteQuickItem(at: model.selectionIndex)
        case 35:
            if model.quickItems.indices.contains(model.selectionIndex) {
                model.togglePin(model.quickItems[model.selectionIndex])
            }
        default:
            let mapping: [UInt16: Int] = [
                18: 0, 19: 1, 20: 2, 21: 3,
                23: 4, 22: 5, 26: 6, 28: 7
            ]
            if let index = mapping[keyCode] { model.pasteQuickItem(at: index) }
        }
    }

    private func positionNearCursor() {
        guard let window, let screen = NSScreen.main else { return }
        let mouse = NSEvent.mouseLocation
        let screenFrame = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }?.visibleFrame ?? screen.visibleFrame
        let margin: CGFloat = 12
        let width = screenFrame.width >= ClipboardPickerConfig.expandedWidth + 2 * margin
            ? ClipboardPickerConfig.expandedWidth : ClipboardPickerConfig.width
        let height = min(ClipboardPickerConfig.maxListHeight + 132, screenFrame.height - 2 * margin)
        window.setContentSize(NSSize(width: width, height: height))
        let frame = window.frame
        let preferredX = mouse.x + margin
        let preferredY = mouse.y - frame.height - margin
        let x = min(max(preferredX, screenFrame.minX + margin), screenFrame.maxX - frame.width - margin)
        let y = min(max(preferredY, screenFrame.minY + margin), screenFrame.maxY - frame.height - margin)
        window.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func bringPanelToFront() {
        let token = presentationToken
        for delay in [0.0, 0.05, 0.15] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, token == self.presentationToken, let window = self.window else { return }
                window.orderFrontRegardless()
                window.makeKey()
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
}

private final class KeyablePanel: NSPanel {
    var localShortcut: ((NSEvent) -> Bool)?

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, localShortcut?(event) == true { return }
        super.sendEvent(event)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
