import AppKit

/// Local events include transparent areas within the panel's rectangular window.
@MainActor
final class ToolPanelOutsideClickMonitor {
    private var local: Any?
    private var global: Any?

    func start(
        panel: NSPanel,
        contains: @escaping (CGPoint, CGSize) -> Bool = ToolPanelOutsideClickMonitor.containsCard,
        dismiss: @escaping () -> Void
    ) {
        stop()
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        local = NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak panel] event in
            guard let panel, panel.isVisible else { return event }
            if event.window !== panel || !contains(event.locationInWindow, panel.frame.size) {
                dismiss()
            }
            return event
        }
        global = NSEvent.addGlobalMonitorForEvents(matching: clicks) { [weak panel] _ in
            guard panel?.isVisible == true else { return }
            dismiss()
        }
    }

    func stop() {
        if let local { NSEvent.removeMonitor(local) }
        if let global { NSEvent.removeMonitor(global) }
        local = nil
        global = nil
    }

    nonisolated static func containsCard(_ point: CGPoint, size: CGSize) -> Bool {
        CGPath(roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 24, cornerHeight: 24,
               transform: nil).contains(point)
    }
}
