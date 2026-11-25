import AppKit
import FilebrowserCore

/// Clickable path components with the filter accented behind them (R2, AS1), editable as text (R3, R4, AS5).
final class PathBarView: NSView, NSTextFieldDelegate {
    private weak var controller: BrowserWindowController?
    private let stack = NSStackView()
    private let filterLabel = NSTextField(labelWithString: "")
    private let field = NSTextField()
    private let completer = PathCompleter()
    private var directory: URL?

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(frame: .zero)
        stack.orientation = .horizontal
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        filterLabel.textColor = .controlAccentColor
        filterLabel.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        field.translatesAutoresizingMaskIntoConstraints = false
        field.delegate = self
        field.isHidden = true
        field.lineBreakMode = .byTruncatingHead
        field.cell?.isScrollable = true
        addSubview(stack)
        addSubview(field)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 28),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            field.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            field.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            field.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Shows `directory` with `filter` behind the last component.
    func show(_ directory: URL?, filter: String) {
        self.directory = directory
        filterLabel.stringValue = filter
        let components = directory.map(Self.components) ?? []
        guard components.map(\.url) != shown else { return }
        shown = components.map(\.url)
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (title, url) in components {
            stack.addArrangedSubview(button(title, url))
            // Root is its own slash; a click on a separator falls through to the bar and starts editing.
            if title != "/" { stack.addArrangedSubview(Self.separator()) }
        }
        stack.addArrangedSubview(filterLabel)
    }

    /// Starts editing the path as text, home shortened to `~` (AS5).
    func beginEditing() {
        if field.isHidden, let directory {
            let home = completer.home.standardizedFileURL.path(percentEncoded: false)
            var path = directory.standardizedFileURL.path(percentEncoded: false)
            if !path.hasSuffix("/") { path += "/" }
            field.stringValue = path.hasPrefix(home) ? "~/" + path.dropFirst(home.count) : path
        }
        stack.isHidden = true
        field.isHidden = false
        window?.makeFirstResponder(field)
        field.currentEditor()?.selectedRange = NSRange(location: (field.stringValue as NSString).length, length: 0)
    }

    /// A click on the empty part of the bar starts editing (AS5).
    override func mouseDown(with event: NSEvent) { beginEditing() }

    /// Tab completes, Enter navigates, Escape restores the components (R3, R4).
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertTab(_:)):
            textView.string = completer.complete(textView.string)
            textView.setSelectedRange(NSRange(location: (textView.string as NSString).length, length: 0))
        case #selector(NSResponder.insertNewline(_:)): commit(textView.string)
        case #selector(NSResponder.cancelOperation(_:)): endEditing(refocus: true)
        default: return false
        }
        return true
    }

    /// Clicking elsewhere cancels, like Escape.
    func controlTextDidEndEditing(_ notification: Notification) { endEditing(refocus: false) }

    /// Goes to a directory, or to the directory of a file with the file selected; otherwise reports and stays.
    private func commit(_ text: String) {
        let url = URL(filePath: completer.expand(text), relativeTo: directory).standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false), isDirectory: &isDirectory) else {
            controller?.showMessage("No such file or folder: \(text)")
            return
        }
        endEditing(refocus: true)
        if isDirectory.boolValue {
            controller?.send(.navigate(url))
        } else {
            controller?.send(.navigate(url.deletingLastPathComponent(), select: url.lastPathComponent))
        }
    }

    private func endEditing(refocus: Bool) {
        guard !field.isHidden else { return }
        field.isHidden = true
        stack.isHidden = false
        if refocus { controller?.focusList() }
    }

    private var shown: [URL] = []

    /// Home is shortened to `~`; the slashes between components are separate labels.
    private static func components(_ directory: URL) -> [(title: String, url: URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.pathComponents
        let parts = directory.standardizedFileURL.pathComponents
        let start = parts.starts(with: home) ? home.count : 1
        var url = URL(filePath: "/" + parts[1..<start].joined(separator: "/"), directoryHint: .isDirectory)
        var result = [(start == 1 ? "/" : "~", url)]
        for part in parts.dropFirst(start) {
            url = url.appending(path: part, directoryHint: .isDirectory)
            result.append((part, url))
        }
        return result
    }

    private func button(_ title: String, _ url: URL) -> NSButton {
        let button = PathButton(title: title, target: self, action: #selector(componentClicked(_:)))
        button.url = url
        button.transfers = controller?.transferActions
        return button
    }

    private static func separator() -> NSTextField {
        let label = NSTextField(labelWithString: "/")
        label.textColor = .secondaryLabelColor
        return label
    }

    @objc private func componentClicked(_ sender: PathButton) {
        guard let url = sender.url else { return }
        controller?.send(.navigate(url))
    }
}

/// A small button per path component that never takes the first responder and accepts dropped items (R40).
private final class PathButton: NSButton {
    var url: URL?
    weak var transfers: TransferActions?

    convenience init(title: String, target: AnyObject, action: Selector) {
        self.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        bezelStyle = .accessoryBarAction
        refusesFirstResponder = true
        font = .systemFont(ofSize: NSFont.systemFontSize)
        contentTintColor = .labelColor
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(sender) }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let operation = url.flatMap { transfers?.dragOperation(sender, into: $0) } ?? []
        showDropHighlight(!operation.isEmpty)
        return operation
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) { showDropHighlight(false) }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        showDropHighlight(false)
        return url.map { transfers?.drop(sender, into: $0) ?? false } ?? false
    }
}
