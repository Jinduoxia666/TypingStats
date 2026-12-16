import SwiftUI
import AppKit

@main
struct TypingStatsApp: App {
    @NSApplicationDelegateAdaptor(TypingStatsDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var fixedInputSource = FixedInputSourceController()

    @StateObject private var menuBarController = MenuBarPanelController()
    @StateObject private var windows = AppWindowController()

    var body: some Scene {
        let _ = menuBarController.configure(state: appState, inputSource: fixedInputSource) {
            [windows, appState, fixedInputSource] in
            windows.showDashboard(state: appState, inputSource: fixedInputSource)
        }
        MenuBarExtra("TypingStats", isInserted: .constant(false)) {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("打开主窗口") {
                    windows.showDashboard(state: appState, inputSource: fixedInputSource)
                }
            }
            CommandGroup(replacing: .appSettings) {
                Button("设置…") {
                    windows.showSettings(state: appState, inputSource: fixedInputSource)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

/// Own windows only while open. Closing drops the hosting view and all page
/// state, while the menu bar continues to own the statistics and monitoring.
@MainActor
final class AppWindowController: NSObject, ObservableObject, NSWindowDelegate {
    private var dashboard: NSWindow?
    private var settings: NSWindow?

    func showDashboard(state: AppState, inputSource: FixedInputSourceController) {
        state.prepareToOpenMainWindow()
        if dashboard == nil {
            let root = DashboardView { [weak self] in
                self?.showSettings(state: state, inputSource: inputSource)
            }
            .environmentObject(state.dashboardStats)
            .environmentObject(state.clipboardViewModel)
            .background(TransparentTitleBarAccessor(cornerRadius: 28))
            dashboard = makeWindow(title: "TypingStats", size: NSSize(width: 980, height: 640),
                                   minimum: NSSize(width: 820, height: 560), content: root)
            dashboard?.setFrameAutosaveName("TypingStatsDashboard")
        }
        present(dashboard)
    }

    func showSettings(state: AppState, inputSource: FixedInputSourceController) {
        if settings == nil {
            let root = SettingsView().environmentObject(state).environmentObject(inputSource)
            settings = makeWindow(title: "TypingStats 设置", size: NSSize(width: 520, height: 460), content: root)
        }
        present(settings)
    }

    private func makeWindow<Content: View>(title: String, size: NSSize, minimum: NSSize? = nil,
                                           content: Content) -> NSWindow {
        var style: NSWindow.StyleMask = [.titled, .closable, .fullSizeContentView]
        if minimum != nil { style.formUnion([.resizable, .miniaturizable]) }
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: style, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.colorSpace = .sRGB
        window.title = title
        if let minimum { window.contentMinSize = minimum }
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        window.contentView = host
        window.center()
        window.delegate = self
        return window
    }

    private func present(_ window: NSWindow?) {
        guard let window else { return }
        AppActivation.showMainWindow()
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow else { return }
        closing.delegate = nil
        closing.contentView = nil
        if closing === dashboard { dashboard = nil }
        if closing === settings { settings = nil }
        guard dashboard == nil, settings == nil else { return }
        AppActivation.returnToMenuBarOnly()
        AppActivation.reclaimAfterClose()
    }
}

extension NSPanel {
    func closeToolPanel() {
        orderOut(nil)
        contentView = nil
        close()
        AppActivation.reclaimAfterClose()
    }
}

enum AppActivation {
    /// Give AppKit time to drain the close event before returning free pages.
    static func reclaimAfterClose() {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5) {
            malloc_zone_pressure_relief(nil, 0)
        }
    }

    static func showMainWindow() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func returnToMenuBarOnly() {
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

private final class TypingStatsDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
