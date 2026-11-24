import AppKit

/// Input fields with validation (name, chmod, symlink path) and confirmations, as sheets on a browser window (R31-R33, AS4).
enum InputSheets {
    /// Asks for text; `submit` returns an error to show while the sheet stays open, or nil to close it (KTD17).
    static func ask(_ title: String, initial: String = "", selecting range: NSRange? = nil, in window: NSWindow,
                    submit: @escaping (String) -> String?) {
        let sheet = InputSheet(title: title, initial: initial, submit: submit)
        // The completion handler holds the sheet's controller until the sheet ends.
        window.beginSheet(sheet.panel) { _ in withExtendedLifetime(sheet) {} }
        sheet.panel.makeFirstResponder(sheet.field)
        sheet.field.currentEditor()?.selectedRange = range ?? NSRange(location: 0, length: (initial as NSString).length)
    }

    /// Asks a yes/no question; runs `confirmed` only after the default button.
    static func confirm(_ message: String, info: String = "", button: String, in window: NSWindow,
                        confirmed: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = info
        alert.addButton(withTitle: button)
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { if $0 == .alertFirstButtonReturn { confirmed() } }
    }
}

/// One text field with an error line under it; OK keeps the sheet open as long as `submit` refuses.
private final class InputSheet: NSObject {
    let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 120), styleMask: [.titled],
                        backing: .buffered, defer: false)
    let field = NSTextField()
    private let error = NSTextField(labelWithString: "")
    private let submit: (String) -> String?

    init(title: String, initial: String, submit: @escaping (String) -> String?) {
        self.submit = submit
        super.init()
        field.stringValue = initial
        error.textColor = .systemRed
        error.lineBreakMode = .byTruncatingMiddle
        let ok = NSButton(title: "OK", target: self, action: #selector(confirm))
        ok.keyEquivalent = "\r"
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(dismiss))
        cancel.keyEquivalent = "\u{1b}"
        let buttons = NSStackView(views: [NSView(), cancel, ok])
        let stack = NSStackView(views: [NSTextField(labelWithString: title), field, error, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
        for view in [field, error, buttons] { view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true }
        panel.contentView = stack
        panel.initialFirstResponder = field
    }

    @objc private func confirm() {
        if let message = submit(field.stringValue) {
            error.stringValue = message
        } else {
            dismiss()
        }
    }

    @objc private func dismiss() {
        panel.sheetParent?.endSheet(panel)
    }
}
