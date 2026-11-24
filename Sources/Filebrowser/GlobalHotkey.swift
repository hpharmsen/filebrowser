import AppKit
import Carbon.HIToolbox
import FilebrowserCore
import os

/// The system-wide hotkey via Carbon `RegisterEventHotKey`: no Accessibility permission (R48, KTD12).
/// A press reopens the app's own bundle, which brings it to the front and opens a window when none is open (AS6).
final class GlobalHotkey {
    private static var shared: GlobalHotkey?
    private let settings: SettingsStore
    private var registered: EventHotKeyRef?

    init(settings: SettingsStore) {
        self.settings = settings
        // The C callback has no context, so it reaches the hotkey through a fixed main-actor property (KTD12).
        Self.shared = self
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            // Carbon delivers hotkey events on the main thread.
            MainActor.assumeIsolated { GlobalHotkey.shared?.pressed() }
            return noErr
        }, 1, &type, nil, nil)
        if !register(settings.hotkey) { Logger.hotkey.error("could not register the stored hotkey") }
    }

    /// Registers `hotkey` and stores it; false when macOS uses or refuses it, and then the old one stays.
    func change(to hotkey: Hotkey) -> Bool {
        guard hotkey != settings.hotkey else { return true }
        guard !Self.systemUses(hotkey), register(hotkey) else { return false }
        settings.hotkey = hotkey
        return true
    }

    /// The new combination is registered before the old one goes, so a refusal leaves the old one working.
    private func register(_ hotkey: Hotkey) -> Bool {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x4642_524B), id: 1) // 'FBRK'
        guard RegisterEventHotKey(hotkey.keyCode, hotkey.modifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr,
              let ref else { return false }
        if let registered { UnregisterEventHotKey(registered) }
        registered = ref
        return true
    }

    /// Carbon accepts a system shortcut such as Cmd+Tab without complaint, so the enabled ones are checked first.
    private static func systemUses(_ hotkey: Hotkey) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr,
              let shortcuts = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        let mask = Hotkey.control | Hotkey.option | Hotkey.command | UInt32(shiftKey)
        return shortcuts.contains { shortcut in
            (shortcut[kHISymbolicHotKeyEnabled] as? Bool) == true
                && (shortcut[kHISymbolicHotKeyCode] as? Int).map(UInt32.init) == hotkey.keyCode
                && (shortcut[kHISymbolicHotKeyModifiers] as? Int).map { UInt32($0) & mask } == hotkey.modifiers & mask
        }
    }

    /// `NSApp.activate()` does not work from the background; reopening the bundle does (KTD12).
    private func pressed() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
    }
}

extension Logger {
    static let hotkey = Logger(subsystem: "nl.harmsen.filebrowser", category: "hotkey")
}
