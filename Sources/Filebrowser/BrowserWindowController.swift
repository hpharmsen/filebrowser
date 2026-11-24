import AppKit
import FilebrowserCore
import Quartz
import UniformTypeIdentifiers

/// One browser window: feeds every input into `BrowserState`, runs its effects and renders the result (KTD4).
final class BrowserWindowController: NSWindowController, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate,
    NSTextFieldDelegate, NSMenuItemValidation, NSToolbarDelegate, NSToolbarItemValidation {
    let settings: SettingsStore
    private(set) var state = BrowserState()
    private(set) lazy var itemActions = ItemActions(controller: self, operations: operations)
    private(set) lazy var transferActions = TransferActions(controller: self, operations: operations)

    private let operations: OperationCenter
    private let onClose: (BrowserWindowController) -> Void
    private lazy var tableView = FileTableView(controller: self)
    private lazy var pathBar = PathBarView(controller: self)
    private lazy var favoritesBar = FavoritesBarView(controller: self)
    private lazy var previewPane = PreviewPaneController(controller: self)
    private let statusLabel = NSTextField(labelWithString: "")
    private let emptyLabel = NSTextField(labelWithString: "")
    private let formatter = ItemFormatter()

    /// What the table shows; held back while a name cell is open (AS12).
    private var shown: (items: [FileItem], rows: [Int]) = ([], [])
    private var rendering = false
    private var renameField: NSTextField?
    private var renaming: URL?
    private var listing: (task: Task<Void, Never>, sequence: Int)?
    private var refreshWaiting = false
    private var watcher: DirectoryWatcher?
    private var watched: URL?
    /// Item to select or scroll to once `directory` has arrived.
    private var afterArrival: (directory: URL, name: String, select: Bool)?
    private var scrollTarget: String?
    private var messageTask: Task<Void, Never>?
    private var loadingTask: Task<Void, Never>?
    private var icons: [String: NSImage] = [:]

    init(directory: URL, settings: SettingsStore, operations: OperationCenter,
         onClose: @escaping (BrowserWindowController) -> Void) {
        self.settings = settings
        self.operations = operations
        self.onClose = onClose
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 640),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        super.init(window: window)
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.tabbingMode = .disallowed
        window.minSize = NSSize(width: 500, height: 300)
        window.contentView = makeContent()
        window.initialFirstResponder = tableView
        let toolbar = NSToolbar(identifier: "Browser")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        window.toolbar = toolbar
        window.toolbarStyle = .unified
        placeWindow(window)
        NotificationCenter.default.addObserver(self, selector: #selector(settingsChanged(_:)),
                                               name: SettingsStore.didChange, object: settings)
        favoritesBar.show(settings.favorites)
        go(to: directory)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Interface

    /// The single input point for mouse, column headers and keys (KTD4).
    func send(_ input: BrowserState.Input) {
        if case .key = input { hideMessage() }
        // At most one listing per window; changes during a listing give one relisting afterwards (KTD7).
        if case .refresh = input, listing != nil {
            refreshWaiting = true
            return
        }
        perform(state.handle(input))
        if case .itemsArrived = input { applyAfterArrival() }
        let arrived = switch input {
        case .itemsArrived, .listingFailed: true
        default: false
        }
        render(reload: arrived)
    }

    /// Navigates to `url`, then selects `item` in it if given; the current directory is relisted instead.
    func go(to url: URL, select item: URL? = nil) {
        let target = URL(filePath: url.path(percentEncoded: false), directoryHint: .isDirectory)
        if let item {
            afterArrival = (target, item.lastPathComponent, true)
        } else if let current = state.directory, let child = Self.child(of: target, toward: current) {
            afterArrival = (target, child, false)
        } else {
            afterArrival = nil
        }
        let same = target.standardizedFileURL.path == state.directory?.standardizedFileURL.path && state.focus != .loading
        send(same ? .refresh : .navigate(target))
    }

    /// Whether the list is first responder, so item commands leave a text field's keys alone (KTD20).
    var listHasFocus: Bool { window?.firstResponder is FileTableView }

    /// Gives the first responder back to the list, for the path editor, input sheets and the preview pane.
    func focusList() { window?.makeFirstResponder(tableView) }

    /// Shows `text` on the status line until the next key or for 5 seconds (KTD17).
    func showMessage(_ text: String) {
        statusLabel.stringValue = text
        statusLabel.isHidden = false
        messageTask?.cancel()
        messageTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { self?.hideMessage() }
        }
    }

    /// Offers the item and transfer actions as extra targets in the responder chain, menu validation included.
    override func supplementalTarget(forAction action: Selector, sender: Any?) -> Any? {
        [itemActions, transferActions].first { $0.responds(to: action) }
            ?? super.supplementalTarget(forAction: action, sender: sender)
    }

    // MARK: Menu commands

    @objc func goBack(_ sender: Any?) { send(.command(.back)) }
    @objc func goForward(_ sender: Any?) { send(.command(.forward)) }
    @objc func editPath(_ sender: Any?) { pathBar.beginEditing() }

    func validateMenuItem(_ item: NSMenuItem) -> Bool { canPerform(item.action) }
    func validateToolbarItem(_ item: NSToolbarItem) -> Bool { canPerform(item.action) }

    private func canPerform(_ action: Selector?) -> Bool {
        switch action {
        case #selector(goBack(_:)): !state.history.back.isEmpty
        case #selector(goForward(_:)): !state.history.forward.isEmpty
        default: true
        }
    }

    // MARK: Quick Look role, forwarded to the preview pane; QLPreviewPanel calls these on the main thread

    nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }

    nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated { previewPane.beginQuickLook(panel) }
    }

    nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated { previewPane.endQuickLook(panel) }
    }

    // MARK: Effects

    private func perform(_ effects: [BrowserState.Effect]) {
        for effect in effects {
            switch effect {
            case let .list(url, sequence): startListing(url, sequence)
            case let .open(urls): urls.forEach { NSWorkspace.shared.open($0) }
            case let .quickLook(urls): previewPane.quickLook(urls)
            case let .startRename(url): beginRename(url)
            case let .perform(command, urls):
                if command == .copy { transferActions.copy(urls) } else { itemActions.perform(command, on: urls) }
            case let .scrollTo(url): scrollTarget = url.lastPathComponent
            case let .message(text): showMessage(text)
            case .cancelListing: cancelListing()
            case let .saveSortOrder(order, url): settings.setSortOrder(order, for: url)
            }
        }
        // A cancelled or failed listing leaves the watcher on its target; point it back at the shown directory.
        if listing == nil { watch(state.directory) }
    }

    /// The watcher starts before the listing; the sort order is read per directory (KTD7, R9).
    private func startListing(_ url: URL, _ sequence: Int) {
        cancelListing()
        watch(url)
        let order = settings.sortOrder(for: url, as: ItemSortOrder.self) ?? ItemSortOrder()
        let task = Task { [weak self] in
            let input: BrowserState.Input
            do throws(ListingError) {
                input = .itemsArrived(try await DirectoryLister.list(url, order: order), order: order, sequence: sequence)
            } catch {
                input = .listingFailed(error, sequence: sequence)
            }
            self?.listingFinished(input, sequence)
        }
        listing = (task, sequence)
        if state.focus == .loading { announceLoading() }
    }

    private func cancelListing() {
        listing?.task.cancel()
        listing = nil
    }

    private func listingFinished(_ input: BrowserState.Input, _ sequence: Int) {
        guard listing?.sequence == sequence else { return }
        listing = nil
        send(input)
        if refreshWaiting {
            refreshWaiting = false
            send(.refresh)
        }
    }

    /// Shows a loading message after 150 ms in Loading (KTD21).
    private func announceLoading() {
        loadingTask?.cancel()
        loadingTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard let self, !Task.isCancelled, state.focus == .loading else { return }
            showMessage("Loading…")
        }
    }

    private func watch(_ url: URL?) {
        guard url != watched else { return }
        watcher?.stop()
        watched = url
        watcher = url.map { url in
            // The handler runs on the watcher's queue; hop to the main actor before touching anything (context.md).
            let watcher = DirectoryWatcher(url: url) { [weak self] _ in
                Task { @MainActor in self?.directoryChanged(url) }
            }
            watcher.start()
            return watcher
        }
    }

    /// A change relists; a vanished directory fails the relisting, which climbs to the nearest parent (AS13).
    private func directoryChanged(_ url: URL) {
        // An event queued before the watcher moved belongs to a directory that is no longer shown.
        guard url == watched else { return }
        send(.refresh)
    }

    private func applyAfterArrival() {
        guard let pending = afterArrival, state.focus != .loading,
              state.directory?.standardizedFileURL.path == pending.directory.standardizedFileURL.path else { return }
        afterArrival = nil
        guard let item = state.items.first(where: { $0.name == pending.name }) else { return }
        if pending.select { _ = state.handle(.userSelected([item.url])) }
        scrollTarget = item.name
    }

    /// The component of `current` directly below `ancestor`, so going up reveals where HP came from (AS7).
    private static func child(of ancestor: URL, toward current: URL) -> String? {
        let up = ancestor.standardizedFileURL.pathComponents, down = current.standardizedFileURL.pathComponents
        return down.count > up.count && down.starts(with: up) ? down[up.count] : nil
    }

    // MARK: Rendering

    /// Writes the state to table, path bar, status line and preview, with table callbacks muted (KTD4).
    private func render(reload: Bool) {
        rendering = true
        defer { rendering = false }
        if renaming == nil {
            if reload || shown.rows != state.visibleRows {
                shown = (state.items, state.visibleRows)
                tableView.reloadData()
            }
            tableView.selectRowIndexes(selectedRows(), byExtendingSelection: false)
        }
        let focus = state.focus
        tableView.enumerateAvailableRowViews { view, row in (view as? FileRowView)?.isTarget = row == 0 && focus == .filter }
        if let name = scrollTarget, let row = row(named: name) {
            tableView.scrollRowToVisible(row)
        }
        scrollTarget = nil
        pathBar.show(state.directory, filter: state.filter)
        emptyLabel.stringValue = state.emptyText ?? ""
        emptyLabel.isHidden = state.emptyText == nil
        if focus != .loading, statusLabel.stringValue == "Loading…" { hideMessage() }
        previewPane.show(state.previewTarget.flatMap(state.item))
        for column in tableView.tableColumns {
            let sorted = column.identifier.rawValue == state.sortOrder.column.rawValue
            let image = state.sortOrder.ascending ? "NSAscendingSortIndicator" : "NSDescendingSortIndicator"
            tableView.setIndicatorImage(sorted ? NSImage(named: image) : nil, in: column)
        }
        window?.title = state.directory?.lastPathComponent ?? "Filebrowser"
        window?.representedURL = state.directory
    }

    /// By name, not URL: names are unique within one directory and cheaper to hash (KTD21).
    private func selectedRows() -> IndexSet {
        let names = Set(state.selection.map(\.lastPathComponent))
        guard !names.isEmpty else { return [] }
        return IndexSet(shown.rows.indices.filter { names.contains(item($0).name) })
    }

    private func item(_ row: Int) -> FileItem { shown.items[shown.rows[row]] }

    private func row(named name: String) -> Int? { shown.rows.indices.first { item($0).name == name } }

    private func hideMessage() {
        messageTask?.cancel()
        statusLabel.isHidden = true
        statusLabel.stringValue = ""
    }

    // MARK: Rename

    /// Opens the name cell with the name selected without extension (AS18).
    private func beginRename(_ url: URL) {
        guard renaming == nil,
              let row = row(named: url.lastPathComponent) else { return }
        tableView.scrollRowToVisible(row)
        guard let field = (tableView.view(atColumn: 0, row: row, makeIfNecessary: true) as? NSTableCellView)?.textField else { return }
        let item = item(row)
        renaming = url
        renameField = field
        field.stringValue = item.name
        field.isEditable = true
        field.delegate = self
        window?.makeFirstResponder(field)
        let name = item.name as NSString
        let length = item.kind == .directory ? name.length : (name.deletingPathExtension as NSString).length
        field.currentEditor()?.selectedRange = NSRange(location: 0, length: length)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard control === renameField else { return false }
        switch selector {
        case #selector(NSResponder.cancelOperation(_:)): endRename()
        case #selector(NSResponder.insertNewline(_:)): commitRename()
        default: return false
        }
        return true
    }

    /// Leaving the cell another way commits, as in Finder.
    func controlTextDidEndEditing(_ notification: Notification) {
        if notification.object as? NSTextField === renameField { commitRename() }
    }

    /// `ItemActions` accepts or refuses the name; a refusal keeps the cell open (AS18).
    private func commitRename() {
        guard let url = renaming, let field = renameField else { return }
        if let error = itemActions.rename(url, to: field.stringValue) {
            showMessage(error)
            if field.currentEditor() == nil { window?.makeFirstResponder(field) }
        } else {
            endRename()
        }
    }

    private func endRename() {
        renaming = nil
        renameField?.isEditable = false
        renameField?.delegate = nil
        renameField = nil
        focusList()
        render(reload: true)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { shown.rows.count }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        guard let id = column?.identifier else { return nil }
        let item = item(row)
        let cell = tableView.makeView(withIdentifier: id, owner: self) as? NSTableCellView ?? makeCell(id)
        switch id.rawValue {
        case "name":
            cell.textField?.stringValue = formatter.name(item)
            cell.imageView?.image = icon(item)
        case "modified": cell.textField?.stringValue = formatter.date(item)
        default: cell.textField?.stringValue = formatter.size(item)
        }
        return cell
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let view = FileRowView()
        view.isTarget = row == 0 && state.focus == .filter
        return view
    }

    /// Clicks, Shift- and Cmd-clicks and right-clicks arrive as a selection input (KTD4).
    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !rendering else { return }
        send(.userSelected(tableView.selectedRowIndexes.map { item($0).url }))
    }

    func tableView(_ tableView: NSTableView, didClick column: NSTableColumn) {
        guard let column = ItemSortOrder.Column(rawValue: column.identifier.rawValue) else { return }
        send(.sortBy(column))
    }

    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> (any NSPasteboardWriting)? {
        self.tableView.dragWriter(forRow: row)
    }

    func tableView(_ tableView: NSTableView, validateDrop info: any NSDraggingInfo, proposedRow row: Int,
                   proposedDropOperation operation: NSTableView.DropOperation) -> NSDragOperation {
        self.tableView.validateFileDrop(info, row: row, operation: operation)
    }

    func tableView(_ tableView: NSTableView, acceptDrop info: any NSDraggingInfo, row: Int,
                   dropOperation operation: NSTableView.DropOperation) -> Bool {
        self.tableView.acceptFileDrop(info, row: row, operation: operation)
    }

    /// A double-click is a click (which selects) followed by Enter on the selection.
    @objc private func rowDoubleClicked() {
        if tableView.clickedRow >= 0 { send(.key(.enter)) }
    }

    private func makeCell(_ id: NSUserInterfaceItemIdentifier) -> NSTableCellView {
        let cell = NSTableCellView()
        cell.identifier = id
        let text = NSTextField(labelWithString: "")
        text.lineBreakMode = .byTruncatingMiddle
        text.translatesAutoresizingMaskIntoConstraints = false
        if id.rawValue != "name" { text.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular) }
        if id.rawValue == "size" { text.alignment = .right }
        cell.addSubview(text)
        cell.textField = text
        var leading = cell.leadingAnchor
        if id.rawValue == "name" {
            let image = NSImageView()
            image.translatesAutoresizingMaskIntoConstraints = false
            cell.addSubview(image)
            cell.imageView = image
            NSLayoutConstraint.activate([
                image.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2),
                image.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                image.widthAnchor.constraint(equalToConstant: 16),
                image.heightAnchor.constraint(equalToConstant: 16),
            ])
            leading = image.trailingAnchor
        }
        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: leading, constant: 4),
            text.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2),
            text.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    /// Icons by type, cached; only packages (apps) get their own icon.
    private func icon(_ item: FileItem) -> NSImage {
        let key = switch item.kind {
        case .package: item.url.path
        case .directory, .symlinkToDirectory: "/"
        default: item.url.pathExtension.lowercased()
        }
        if let icon = icons[key] { return icon }
        let icon = switch item.kind {
        case .package: NSWorkspace.shared.icon(forFile: key)
        case .directory, .symlinkToDirectory: NSWorkspace.shared.icon(for: .folder)
        default: NSWorkspace.shared.icon(for: UTType(filenameExtension: key) ?? .data)
        }
        icons[key] = icon
        return icon
    }

    // MARK: Window

    /// Path bar, status line, favorites bar, and below them the list beside the preview pane (R1, KTD17).
    private func makeContent() -> NSView {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.doubleAction = #selector(rowDoubleClicked)
        let scroll = NSScrollView()
        scroll.documentView = tableView
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        emptyLabel.textColor = .secondaryLabelColor
        emptyLabel.isHidden = true
        let list = NSView()
        for view in [scroll, emptyLabel] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            list.addSubview(view)
        }
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: list.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: list.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: list.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: list.trailingAnchor),
            emptyLabel.centerXAnchor.constraint(equalTo: list.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: list.centerYAnchor),
        ])
        list.frame.size.width = 700
        previewPane.view.frame.size.width = 280
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin
        split.addArrangedSubview(list)
        split.addArrangedSubview(previewPane.view)
        // The list takes up window resizing, so the preview keeps its width.
        split.setHoldingPriority(.defaultLow - 1, forSubviewAt: 0)
        split.autosaveName = "PreviewSplit"
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.isHidden = true
        let stack = NSStackView(views: [pathBar, statusLabel, favoritesBar, split])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 0
        for view in stack.arrangedSubviews {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: view === statusLabel ? -16 : 0).isActive = true
        }
        split.setContentHuggingPriority(.defaultLow - 1, for: .vertical)
        return stack
    }

    /// The first window restores its saved frame; later ones cascade from the key window (R47).
    private func placeWindow(_ window: NSWindow) {
        if window.setFrameAutosaveName("BrowserWindow") {
            if !window.setFrameUsingName("BrowserWindow") { window.center() }
        } else if let key = NSApp.keyWindow {
            window.setFrame(key.frame, display: false)
            window.setFrameTopLeftPoint(window.cascadeTopLeft(from: NSPoint(x: key.frame.minX, y: key.frame.maxY)))
        } else {
            window.center()
        }
    }

    /// Stops listing and watching and lets go of everything that outlives the window (U10 step 4).
    func windowWillClose(_ notification: Notification) {
        cancelListing()
        loadingTask?.cancel()
        messageTask?.cancel()
        watch(nil)
        NotificationCenter.default.removeObserver(self)
        if QLPreviewPanel.sharedPreviewPanelExists(), let panel = QLPreviewPanel.shared(),
           panel.currentController as AnyObject? === self {
            panel.orderOut(nil)
        }
        previewPane.close()
        onClose(self)
    }

    @objc private func settingsChanged(_ notification: Notification) {
        if notification.userInfo?[SettingsStore.changeKey] as? String == SettingsStore.Change.favorites.rawValue {
            favoritesBar.show(settings.favorites)
        }
    }

    // MARK: Toolbar

    private static let backForward = NSToolbarItem.Identifier("backForward")

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.backForward] }
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.backForward] }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let items = [("chevron.left", "Back", #selector(goBack(_:))), ("chevron.right", "Forward", #selector(goForward(_:)))]
            .map { symbol, label, action in
                let item = NSToolbarItem(itemIdentifier: NSToolbarItem.Identifier(label))
                item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
                item.label = label
                item.action = action
                return item
            }
        let group = NSToolbarItemGroup(itemIdentifier: id)
        group.subitems = items
        group.isNavigational = true
        return group
    }
}
