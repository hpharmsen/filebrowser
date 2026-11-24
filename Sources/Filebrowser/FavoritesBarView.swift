import AppKit

/// The favorites bar above the list (R26, R27): one button per favorite, the rest behind a menu at the end (AS23).
final class FavoritesBarView: NSView {
    private static let inset: CGFloat = 6
    private weak var controller: BrowserWindowController?
    private var buttons: [NSButton] = []
    private var urls: [URL] = []
    private lazy var overflow: NSButton = {
        let button = Self.makeButton(title: "»", target: self, action: #selector(showOverflow(_:)))
        button.toolTip = "More favorites"
        addSubview(button)
        return button
    }()

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(frame: .zero)
        heightAnchor.constraint(equalToConstant: 28).isActive = true
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Shows `favorites` in display order; called on start and on every change.
    func show(_ favorites: [URL]) {
        buttons.forEach { $0.removeFromSuperview() }
        urls = favorites
        buttons = favorites.enumerated().map { index, url in
            let button = Self.makeButton(title: url.lastPathComponent, target: self, action: #selector(open(_:)))
            button.tag = index
            button.toolTip = url.path(percentEncoded: false)
            button.alphaValue = Self.isExistingDirectory(url) ? 1 : 0.4
            let menu = NSMenu()
            let remove = menu.addItem(withTitle: "Remove from favorites", action: #selector(remove(_:)), keyEquivalent: "")
            remove.target = self
            remove.representedObject = url
            button.menu = menu
            addSubview(button)
            return button
        }
        needsLayout = true
    }

    /// Places the buttons left to right; when they do not all fit, the overflow button takes the right end.
    override func layout() {
        super.layout()
        buttons.forEach { $0.sizeToFit() }
        overflow.sizeToFit()
        let total = buttons.reduce(Self.inset) { $0 + $1.frame.width } + Self.inset
        let limit = bounds.width - Self.inset - (total > bounds.width ? overflow.frame.width : 0)
        var x = Self.inset
        for button in buttons {
            button.isHidden = x + button.frame.width > limit
            button.frame.origin = NSPoint(x: x, y: (bounds.height - button.frame.height) / 2)
            x += button.frame.width
        }
        overflow.isHidden = total <= bounds.width
        overflow.frame.origin = NSPoint(x: bounds.width - Self.inset - overflow.frame.width,
                                        y: (bounds.height - overflow.frame.height) / 2)
    }

    /// Navigates to the favorite; a vanished one gives a message and keeps the current directory (AS13).
    @objc private func open(_ sender: Any) {
        let tag = (sender as? NSMenuItem)?.tag ?? (sender as? NSControl)?.tag ?? -1
        guard urls.indices.contains(tag) else { return }
        controller?.send(.navigate(urls[tag]))
        controller?.focusList()
    }

    @objc private func remove(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        controller?.settings.removeFavorite(url)
    }

    /// Lists the favorites that did not fit.
    @objc private func showOverflow(_ sender: NSButton) {
        let menu = NSMenu()
        for button in buttons where button.isHidden {
            let item = menu.addItem(withTitle: button.title, action: #selector(open(_:)), keyEquivalent: "")
            item.target = self
            item.tag = button.tag
            item.toolTip = button.toolTip
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
    }

    // MARK: Dropping (R27, R40)

    /// On a button: a move or copy into that favorite. Between the buttons: directories become favorites.
    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(sender) }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let (target, operation) = drop(sender)
        highlight(target)
        return operation
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) { highlight(nil) }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        highlight(nil)
        let (target, operation) = drop(sender)
        guard !operation.isEmpty else { return false }
        if let button = target as? NSButton {
            return controller?.transferActions.drop(sender, into: urls[button.tag]) ?? false
        }
        // A symlink becomes a favorite as the directory it points to.
        TransferActions.fileURLs(sender.draggingPasteboard).forEach { controller?.settings.addFavorite($0.resolvingSymlinksInPath()) }
        return true
    }

    /// The view that lights up for the drop and what the drop would do.
    private func drop(_ info: any NSDraggingInfo) -> (NSView?, NSDragOperation) {
        let point = convert(info.draggingLocation, from: nil)
        if let button = buttons.first(where: { !$0.isHidden && $0.frame.contains(point) }) {
            let operation = controller?.transferActions.dragOperation(info, into: urls[button.tag]) ?? []
            return (operation.isEmpty ? nil : button, operation)
        }
        let dropped = TransferActions.fileURLs(info.draggingPasteboard)
        return !dropped.isEmpty && dropped.allSatisfy(Self.isFolder) ? (self, .link) : (nil, [])
    }

    private func highlight(_ target: NSView?) {
        ([self] + buttons as [NSView]).forEach { $0.showDropHighlight($0 === target) }
    }

    /// A directory, or a symlink to one, that is not a package, so an app never becomes a favorite.
    private static func isFolder(_ url: URL) -> Bool {
        let values = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }

    private static func makeButton(title: String, target: AnyObject, action: Selector) -> NSButton {
        let button = NSButton(title: title, target: target, action: action)
        button.bezelStyle = .recessed
        button.showsBorderOnlyWhileMouseInside = true
        button.controlSize = .small
        button.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        button.refusesFirstResponder = true
        return button
    }

    private static func isExistingDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path(percentEncoded: false), isDirectory: &isDirectory)
            && isDirectory.boolValue
    }
}
