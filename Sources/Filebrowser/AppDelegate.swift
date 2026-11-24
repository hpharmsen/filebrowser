import AppKit
import FilebrowserCore

/// Owns the app lifecycle, the windows, the settings and the operations (KTD9, AS6).
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = SettingsStore()
    let operations = OperationCenter()
    private var controllers: [BrowserWindowController] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSWindow.allowsAutomaticWindowTabbing = false
        NSApp.mainMenu = MainMenu.make()
        // A URL from `open -a` may already have opened a window (KTD13).
        if controllers.isEmpty { openWindow() }
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// A Dock click without windows opens one in home (AS6).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if controllers.isEmpty { openWindow() }
        return true
    }

    @objc func newWindow(_ sender: Any?) { openWindow() }

    /// Opens a new window on `directory` (R46).
    @discardableResult
    func openWindow(at directory: URL = FileManager.default.homeDirectoryForCurrentUser) -> BrowserWindowController {
        let controller = BrowserWindowController(directory: directory, settings: settings, operations: operations) { [weak self] closed in
            self?.controllers.removeAll { $0 === closed }
        }
        controllers.append(controller)
        controller.showWindow(nil)
        return controller
    }
}
