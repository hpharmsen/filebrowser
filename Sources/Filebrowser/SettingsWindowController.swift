import AppKit
import Carbon.HIToolbox
import FilebrowserCore

/// The settings window: the system-wide hotkey (R48, KTD12) and Filebrowser as the Show in Finder viewer.
final class SettingsWindowController: NSWindowController {
    private let hotkey: GlobalHotkey
    private let recorder: HotkeyRecorder
    private let message = NSTextField(labelWithString: "")
    private let viewer: FileViewerSetting
    private let viewerSwitch = NSButton(checkboxWithTitle: "Use Filebrowser for Show in Finder", target: nil, action: nil)
    private let viewerMessage = NSTextField(wrappingLabelWithString: "Applies to apps that start after the change.")

    init(hotkey: GlobalHotkey, current: Hotkey, viewer: FileViewerSetting) {
        self.hotkey = hotkey
        self.viewer = viewer
        recorder = HotkeyRecorder(current)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 200),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Settings"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        recorder.onRecord = { [weak self] in self?.record($0) }
        message.textColor = .secondaryLabelColor
        message.stringValue = "Click the field and press a new combination."
        viewerSwitch.target = self
        viewerSwitch.action = #selector(toggleViewer(_:))
        viewerMessage.textColor = .secondaryLabelColor
        viewerMessage.preferredMaxLayoutWidth = 340
        let stack = NSStackView(views: [NSTextField(labelWithString: "Bring Filebrowser to the front with:"), recorder, message,
                                        viewerSwitch, viewerMessage])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        stack.setCustomSpacing(20, after: message)
        recorder.widthAnchor.constraint(equalToConstant: 200).isActive = true
        recorder.heightAnchor.constraint(equalToConstant: 26).isActive = true
        viewerMessage.widthAnchor.constraint(equalToConstant: 340).isActive = true
        window.contentView = stack
        window.setContentSize(stack.fittingSize)
        window.center()
    }

    /// The switch shows the real `NSFileViewer` value each time the window opens (R4).
    override func showWindow(_ sender: Any?) {
        viewerSwitch.state = viewer.isEnabled ? .on : .off
        super.showWindow(sender)
    }

    /// A failed save puts the switch back and says so (R6).
    @objc private func toggleViewer(_ sender: NSButton) {
        let on = sender.state == .on
        if viewer.setEnabled(on) {
            viewerMessage.textColor = .secondaryLabelColor
            viewerMessage.stringValue = on ? "Show in Finder opens Filebrowser in apps that start from now on. Restart a running app to use it."
                                           : "Show in Finder goes to Finder again in apps that start from now on."
        } else {
            sender.state = on ? .off : .on
            viewerMessage.textColor = .systemRed
            viewerMessage.stringValue = "macOS did not save the setting; nothing changed."
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// A combination without Cmd or Ctrl is refused with the reason; a refusal by macOS keeps the old one.
    private func record(_ candidate: Hotkey) {
        message.textColor = .systemRed
        if candidate.modifiers & (Hotkey.command | Hotkey.control) == 0 {
            message.stringValue = "Use Cmd or Ctrl in the combination; \(HotkeyRecorder.describe(candidate)) alone would block typing."
        } else if hotkey.change(to: candidate) {
            recorder.show(candidate)
            message.textColor = .secondaryLabelColor
            message.stringValue = "\(HotkeyRecorder.describe(candidate)) now brings Filebrowser to the front."
        } else {
            message.stringValue = "macOS refused \(HotkeyRecorder.describe(candidate)); probably already in use. The old one stays."
        }
    }
}

/// A field that records one key combination on click; Escape stops recording.
private final class HotkeyRecorder: NSView {
    var onRecord: ((Hotkey) -> Void)?
    private let label = NSTextField(labelWithString: "")
    private var shown: Hotkey

    init(_ hotkey: Hotkey) {
        shown = hotkey
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 5
        layer?.borderWidth = 1
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ hotkey: Hotkey) {
        shown = hotkey
        refresh()
    }

    override var acceptsFirstResponder: Bool { true }
    override func becomeFirstResponder() -> Bool { defer { refresh() }; return true }
    override func resignFirstResponder() -> Bool { defer { refresh() }; return true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }

    /// Cmd combinations arrive here before the main menu sees them.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self else { return false }
        keyDown(with: event)
        return true
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) { return _ = window?.makeFirstResponder(nil) }
        onRecord?(Hotkey(keyCode: UInt32(event.keyCode), modifiers: Self.carbon(event.modifierFlags)))
    }

    private var isRecording: Bool { window?.firstResponder === self }

    private func refresh() {
        label.stringValue = isRecording ? "Press a combination…" : Self.describe(shown)
        layer?.borderColor = (isRecording ? NSColor.controlAccentColor : NSColor.separatorColor).cgColor
    }

    private static func carbon(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        [(NSEvent.ModifierFlags.control, Hotkey.control), (.option, Hotkey.option), (.shift, UInt32(shiftKey)),
         (.command, Hotkey.command)].reduce(0) { flags.contains($1.0) ? $0 | $1.1 : $0 }
    }

    /// Such as `⌃⌥⌘F`, with the key as the current keyboard layout prints it.
    static func describe(_ hotkey: Hotkey) -> String {
        let symbols = [(Hotkey.control, "⌃"), (Hotkey.option, "⌥"), (UInt32(shiftKey), "⇧"), (Hotkey.command, "⌘")]
        return symbols.filter { hotkey.modifiers & $0.0 != 0 }.map(\.1).joined() + keyName(hotkey.keyCode)
    }

    private static func keyName(_ code: UInt32) -> String {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return "#\(code)" }
        let layout = unsafeBitCast(data, to: CFData.self)
        var dead: UInt32 = 0, length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        let status = UCKeyTranslate(unsafeBitCast(CFDataGetBytePtr(layout), to: UnsafePointer<UCKeyboardLayout>.self),
                                    UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                    OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, chars.count, &length, &chars)
        let name = String(utf16CodeUnits: chars, count: length).uppercased()
        return status == noErr && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? name : "#\(code)"
    }
}
