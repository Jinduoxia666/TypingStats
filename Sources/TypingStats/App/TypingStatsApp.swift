import SwiftUI
import AppKit

@main
struct TypingStatsApp: App {
    @NSApplicationDelegateAdaptor(TypingStatsDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var fixedInputSource = FixedInputSourceController()

    @StateObject private var menuBarController = MenuBarPanelController()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        let _ = menuBarController.configure(
            state: appState, inputSource: fixedInputSource, openWindow: openWindow
        )
        // Keep menu-only launch behavior on macOS 13 and 14. The visible status
        // item and its panel are owned by MenuBarPanelController.
        MenuBarExtra("TypingStats", isInserted: .constant(false)) {
            EmptyView()
        }
        mainWindow

        Settings {
            SettingsView()
                .environmentObject(appState)
                .environmentObject(fixedInputSource)
        }
    }

    private var mainWindow: some Scene {
        Window("TypingStats", id: "main") {
            DashboardView()
                .environmentObject(appState.dashboardStats)
                .environmentObject(appState.clipboardViewModel)
                .frame(minWidth: 820, minHeight: 560)
                .background(TransparentTitleBarAccessor(cornerRadius: 28))
                .background(
                    WindowCloseObserver {
                        AppActivation.returnToMenuBarOnly()
                    }
                )
                .onAppear {
                    appState.prepareToOpenMainWindow()
                    AppActivation.showMainWindow()
                }
                .onDisappear {
                    AppActivation.returnToMenuBarOnly()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 980, height: 640)
        .windowResizability(.contentMinSize)

    }
}

enum AppActivation {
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

private struct WindowCloseObserver: NSViewRepresentable {
    let onClose: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onClose: onClose)
    }

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.coordinator = context.coordinator
        return view
    }

    func updateNSView(_ nsView: ObserverView, context: Context) {
        context.coordinator.onClose = onClose
    }

    static func dismantleNSView(_ nsView: ObserverView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class ObserverView: NSView {
        weak var coordinator: Coordinator?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            coordinator?.attach(to: window)
        }
    }

    final class Coordinator {
        var onClose: () -> Void
        private weak var observedWindow: NSWindow?
        private var closeObserver: NSObjectProtocol?

        init(onClose: @escaping () -> Void) {
            self.onClose = onClose
        }

        deinit {
            detach()
        }

        func attach(to window: NSWindow?) {
            guard observedWindow !== window else { return }
            detach()
            observedWindow = window

            guard let window else { return }
            closeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.onClose()
            }
        }

        func detach() {
            if let closeObserver {
                NotificationCenter.default.removeObserver(closeObserver)
            }
            closeObserver = nil
            observedWindow = nil
        }
    }
}
