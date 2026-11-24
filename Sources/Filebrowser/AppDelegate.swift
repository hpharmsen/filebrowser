import AppKit
import FilebrowserCore

/// Owns the app lifecycle, the windows, the settings, the hotkey and the operations (KTD9, KTD12, KTD13, AS6).
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = SettingsStore()
    let operations = OperationCenter()
    private var controllers: [BrowserWindowController] = []
    private lazy var hotkey = GlobalHotkey(settings: settings)
    private var settingsWindow: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSWindow.allowsAutomaticWindowTabbing = false
        NSApp.mainMenu = MainMenu.make()
        _ = hotkey
        // A URL from `open -a` may already have opened a window (KTD13).
        if controllers.isEmpty { openWindow() }
        NSApp.activate()
    }

    /// `open -a` and `fb` deliver directories here, at a cold start before `applicationDidFinishLaunching` (KTD13, R49).
    /// Each opens a new window; a file opens its directory.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            // Resolve first: isDirectoryKey does not follow a final symlink; the window keeps the logical path (AS8).
            let isDirectory = (try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
            openWindow(at: isDirectory ? url : url.deletingLastPathComponent())
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// A Dock click or the hotkey without windows opens one in home (AS6).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if controllers.isEmpty { openWindow() }
        return true
    }

    /// Quitting during an operation asks first; cancel-and-quit waits until the temporary items are gone (AS16).
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard operations.isRunning else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = "A copy or move is still running."
        alert.informativeText = "Cancelling removes the item that was half copied."
        alert.addButton(withTitle: "Cancel and Quit")
        alert.addButton(withTitle: "Continue")
        guard alert.runModal() == .alertFirstButtonReturn else { return .terminateCancel }
        Task { [operations] in
            await operations.cancelAll()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    @objc func newWindow(_ sender: Any?) { openWindow() }

    @objc func showSettings(_ sender: Any?) {
        settingsWindow = settingsWindow ?? SettingsWindowController(hotkey: hotkey, current: settings.hotkey)
        settingsWindow?.showWindow(nil)
    }

    /// Opens a new window on `directory` (R46).
    func openWindow(at directory: URL = FileManager.default.homeDirectoryForCurrentUser) {
        let controller = BrowserWindowController(directory: directory, settings: settings, operations: operations) { [weak self] closed in
            self?.controllers.removeAll { $0 === closed }
        }
        controllers.append(controller)
        controller.showWindow(nil)
    }
}
