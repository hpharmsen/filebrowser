import AppKit

/// Clickable path components with the filter accented behind them (R2, AS1).
final class PathBarView: NSView {
    private weak var controller: BrowserWindowController?
    private let stack = NSStackView()
    private let filterLabel = NSTextField(labelWithString: "")

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(frame: .zero)
        stack.orientation = .horizontal
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        filterLabel.textColor = .controlAccentColor
        filterLabel.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        addSubview(stack)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 28),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Shows `directory` with `filter` behind the last component.
    func show(_ directory: URL?, filter: String) {
        filterLabel.stringValue = filter
        let components = directory.map(Self.components) ?? []
        guard components.map(\.url) != shown else { return }
        shown = components.map(\.url)
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (title, url) in components { stack.addArrangedSubview(button(title, url)) }
        stack.addArrangedSubview(filterLabel)
    }

    /// Starts editing the path as text (AS5); U11 fills this in.
    func beginEditing() {}

    private var shown: [URL] = []

    /// Home is shortened to `~`; every component ends in `/`.
    private static func components(_ directory: URL) -> [(title: String, url: URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.pathComponents
        let parts = directory.standardizedFileURL.pathComponents
        let start = parts.starts(with: home) ? home.count : 1
        var url = URL(filePath: "/" + parts[1..<start].joined(separator: "/"), directoryHint: .isDirectory)
        var result = [(start == 1 ? "/" : "~/", url)]
        for part in parts.dropFirst(start) {
            url = url.appending(path: part, directoryHint: .isDirectory)
            result.append((part + "/", url))
        }
        return result
    }

    private func button(_ title: String, _ url: URL) -> NSButton {
        let button = PathButton(title: title, target: self, action: #selector(componentClicked(_:)))
        button.url = url
        return button
    }

    @objc private func componentClicked(_ sender: PathButton) {
        guard let url = sender.url else { return }
        controller?.go(to: url)
    }
}

/// A borderless path component that never takes the first responder.
private final class PathButton: NSButton {
    var url: URL?

    convenience init(title: String, target: AnyObject, action: Selector) {
        self.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        isBordered = false
        refusesFirstResponder = true
        font = .systemFont(ofSize: NSFont.systemFontSize)
        contentTintColor = .labelColor
    }
}
