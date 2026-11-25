import Foundation

/// The state machine of one window: owns the Keyboard contract (KTD3, KTD4, KTD20).
public struct BrowserState: Sendable {
    public enum Focus: Sendable, Hashable { case filter, list, loading }

    /// Keys from the text input route; text includes space and `/`.
    public enum Key: Sendable, Hashable { case text(String), up, down, enter, backspace, escape, tab }

    /// Cmd combinations that reach the state through the menu.
    public enum Command: Sendable, Hashable { case rename, copy, duplicate, copyPath, trash, selectAll, back, forward }

    public enum Input: Sendable {
        case key(Key, repeated: Bool = false)
        case command(Command)
        case userSelected([URL])
        /// Column header click: the shell relists sorted in the background (KTD15).
        case sortBy(ItemSortOrder.Column)
        case itemsArrived([FileItem], order: ItemSortOrder, sequence: Int)
        case listingFailed(ListingError, sequence: Int)
        case navigate(URL, select: String? = nil)
        /// The directory changed outside the app (R13).
        case refresh
    }

    public enum Effect: Sendable, Hashable {
        case list(URL, sequence: Int)
        case open([URL])
        case quickLook([URL])
        case startRename(URL)
        case perform(Command, [URL])
        case scrollTo(URL)
        case message(String)
        case cancelListing
        case saveSortOrder(ItemSortOrder, for: URL)
    }

    public static let emptyFolderText = "Folder is empty"
    public static let noMatchesText = "No matches"
    public static let noPermissionText = "No permission to read this folder"

    public private(set) var directory: URL?
    public private(set) var items: [FileItem] = []
    public private(set) var visibleRows: [Int] = []
    public private(set) var filter = ""
    public private(set) var focus = Focus.filter
    public private(set) var selection: [URL] = []
    public private(set) var sortOrder = ItemSortOrder()
    public private(set) var history = NavigationHistory()

    /// How a pending listing changes the window; only `refresh` keeps filter, focus and selection.
    private enum Move: Sendable { case visit, back, forward, refresh, recover }
    /// `select` names the item to select once the listing arrives.
    private var pending: (url: URL, sequence: Int, move: Move, select: String?)?
    private var sequence = 0
    private var queue: [(key: Key, repeated: Bool)] = []
    private var refreshQueued = false
    private var queuedSelect: String?
    private var denied = false
    private var typeBuffer = ""
    private var lastTypeSelect: ContinuousClock.Instant?

    public init() {}

    /// Item shown in the preview pane (AS25).
    public var previewTarget: URL? {
        switch focus {
        case .loading: nil
        case .list: selection.count == 1 ? selection[0] : nil
        case .filter: visibleRows.first.map { items[$0].url }
        }
    }

    /// Items an item command acts on (AS2).
    public var commandTargets: [URL] {
        switch focus {
        case .loading: []
        case .list: selection
        case .filter: filter.isEmpty ? [] : visibleRows.prefix(1).map { items[$0].url }
        }
    }

    /// Text shown in place of an empty list (R11, R12).
    public var emptyText: String? {
        guard visibleRows.isEmpty else { return nil }
        if denied { return Self.noPermissionText }
        return items.isEmpty || filter.isEmpty ? Self.emptyFolderText : Self.noMatchesText
    }

    /// Applies one input and returns what the shell must do.
    public mutating func handle(_ input: Input, at now: ContinuousClock.Instant = .now) -> [Effect] {
        switch input {
        case let .key(key, repeated):
            return focus == .loading ? enqueue(key, repeated) : press(key, repeated, now)
        case let .command(command):
            return perform(command)
        case let .userSelected(urls):
            guard focus != .loading else { return [] }
            selection = urls
            focus = urls.isEmpty ? .filter : .list
            return []
        case let .sortBy(column):
            guard focus != .loading, let directory else { return [] }
            sortOrder = sortOrder.toggled(column)
            return [.saveSortOrder(sortOrder, for: directory)] + start(directory, .refresh)
        case .refresh:
            return refresh(select: nil)
        case let .navigate(url, name):
            let target = URL(filePath: url.path(percentEncoded: false), directoryHint: .isDirectory)
            guard focus != .loading, target.standardizedFileURL.path == directory?.standardizedFileURL.path else {
                return start(target, .visit, select: name)
            }
            return refresh(select: name)
        case let .itemsArrived(items, order, sequence):
            guard let p = pending, p.sequence == sequence else { return [] }
            pending = nil
            sortOrder = order
            denied = false
            let effects = p.move == .refresh
                ? refreshed(items) + reveal(p.select)
                : complete(p.url, p.move, items, now, select: p.select)
            return effects + queuedRefresh()
        case let .listingFailed(error, sequence):
            guard let p = pending, p.sequence == sequence else { return [] }
            pending = nil
            return failed(error, p.url, p.move, now) + queuedRefresh()
        }
    }

    // MARK: Keys

    /// Keys during Loading wait for the items; Escape aborts instead (KTD4, AS28).
    private mutating func enqueue(_ key: Key, _ repeated: Bool) -> [Effect] {
        if key == .escape {
            pending = nil
            queue = []
            refreshQueued = false
            queuedSelect = nil
            focus = .filter
            return [.cancelListing]
        }
        // Tab does nothing in any state; at most 64 keys wait, so a held key cannot pile up (KTD4).
        if key != .tab, queue.count < 64 { queue.append((key, repeated)) }
        return []
    }

    private mutating func press(_ key: Key, _ repeated: Bool, _ now: ContinuousClock.Instant) -> [Effect] {
        switch key {
        case .text("/"):
            return repeated ? [] : slash()
        case .text(" ") where focus == .list:
            return selection.isEmpty ? [] : [.quickLook(selection)]
        case let .text(text) where focus == .list:
            typeSelect(text, now)
            return []
        case let .text(text):
            setFilter(filter + text)
            return []
        case .enter:
            return repeated ? [] : enter()
        case .backspace:
            if !filter.isEmpty {
                setFilter(String(filter.dropLast()))
                return []
            }
            guard !repeated, let directory, directory.path != "/" else { return [] }
            return start(directory.deletingLastPathComponent(), .visit)
        case .escape:
            setFilter("")
            focus = .filter
            selection = []
            return []
        case .down:
            guard !visibleRows.isEmpty else { return [] }
            let row = focus == .list ? min((selectedRow ?? -1) + 1, visibleRows.count - 1) : 0
            focus = .list
            selection = [items[visibleRows[row]].url]
            return []
        case .up:
            guard focus == .list else { return [] }
            if let row = selectedRow, row > 0 {
                selection = [items[visibleRows[row - 1]].url]
            } else {
                selection = []
                focus = .filter
            }
            return []
        case .tab:
            return []
        }
    }

    /// Opens the first non-package directory, or the single selected one (R14, R21, AS26).
    private mutating func slash() -> [Effect] {
        let target = focus == .list
            ? (selection.count == 1 ? item(selection[0]) : nil)
            : visibleRows.first { items[$0].kind.isDirectoryLike }.map { items[$0] }
        guard let target, target.kind.isDirectoryLike else { return [] }
        return open(target)
    }

    /// Opens the top row, or the selection; several items open only the files (R15, AS26).
    private mutating func enter() -> [Effect] {
        if focus == .filter {
            guard let row = visibleRows.first else { return [] }
            return open(items[row])
        }
        let selected = selection.compactMap(item)
        if selected.count == 1 { return open(selected[0]) }
        let files = selected.filter { !$0.kind.isDirectoryLike }.map(\.url)
        return files.isEmpty ? [] : [.open(files)]
    }

    /// Directories open on their logical path, so Backspace returns past a symlink (AS8).
    private mutating func open(_ item: FileItem) -> [Effect] {
        switch item.kind {
        case .directory, .symlinkToDirectory:
            guard let directory else { return [] }
            return start(directory.appending(path: item.name, directoryHint: .isDirectory), .visit)
        case .brokenSymlink:
            return [.message("\(item.name) is a broken symlink")]
        case .file, .package, .symlinkToFile:
            return [.open([item.url])]
        }
    }

    /// Jumps to the first visible row starting with the typed buffer (AS10).
    private mutating func typeSelect(_ text: String, _ now: ContinuousClock.Instant) {
        if let last = lastTypeSelect, now - last <= .seconds(1) { typeBuffer += text } else { typeBuffer = text }
        lastTypeSelect = now
        let needle = FileItem.searchName(for: typeBuffer)
        if let row = visibleRows.first(where: { items[$0].searchName.hasPrefix(needle) }) {
            selection = [items[row].url]
        }
    }

    // MARK: Commands

    private mutating func perform(_ command: Command) -> [Effect] {
        switch command {
        case .back:
            return history.back.last.map { start($0, .back) } ?? []
        case .forward:
            return history.forward.last.map { start($0, .forward) } ?? []
        case .selectAll:
            guard focus != .loading, !visibleRows.isEmpty else { return [] }
            selection = visibleRows.map { items[$0].url }
            focus = .list
            return []
        case .rename:
            let targets = commandTargets
            return targets.count == 1 ? [.startRename(targets[0])] : []
        case .copy, .duplicate, .copyPath, .trash:
            let targets = commandTargets
            return targets.isEmpty ? [] : [.perform(command, targets)]
        }
    }

    // MARK: Listings

    /// Requests a listing; every move except refresh enters Loading with an empty filter (AS7).
    private mutating func start(_ url: URL, _ move: Move, select: String? = nil) -> [Effect] {
        let cancel: [Effect] = pending == nil ? [] : [.cancelListing]
        sequence += 1
        pending = (url, sequence, move, select)
        if move != .refresh {
            focus = .loading
            selection = []
            queue = []
            queuedSelect = nil
            setFilter("")
        }
        return cancel + [.list(url, sequence: sequence)]
    }

    /// Relists the shown directory in place; during a listing one relisting follows it instead (KTD7).
    private mutating func refresh(select name: String?) -> [Effect] {
        guard pending == nil else {
            refreshQueued = true
            if let name { queuedSelect = name }
            return []
        }
        return directory.map { start($0, .refresh, select: name) } ?? []
    }

    /// The one relisting owed to refreshes during the last listing, unless another listing already runs (KTD7).
    private mutating func queuedRefresh() -> [Effect] {
        guard refreshQueued, pending == nil else { return [] }
        refreshQueued = false
        defer { queuedSelect = nil }
        return refresh(select: queuedSelect)
    }

    /// Finishes a navigation, then replays the keys typed while loading.
    private mutating func complete(_ url: URL, _ move: Move, _ items: [FileItem], _ now: ContinuousClock.Instant,
                                   select: String? = nil) -> [Effect] {
        let old = directory
        if let old {
            switch move {
            case .back: history.goBack(from: old)
            case .forward: history.goForward(from: old)
            case .visit, .recover, .refresh: history.visit(from: old)
            }
        }
        directory = url
        self.items = items
        focus = .filter
        setFilter("")
        var effects: [Effect] = []
        if let old, move == .recover { effects.append(.message("\(old.lastPathComponent) no longer exists")) }
        if let select {
            effects += reveal(select)
        } else if let old {
            // Going up or back brings the directory HP came from into view (AS7).
            let up = url.standardizedFileURL.pathComponents, down = old.standardizedFileURL.pathComponents
            let name = down.count > up.count && down.starts(with: up) ? down[up.count]
                : move == .back ? old.lastPathComponent : nil
            if let origin = items.first(where: { $0.name == name }) { effects.append(.scrollTo(origin.url)) }
        }
        let queued = queue
        queue = []
        for (key, repeated) in queued { effects += handle(.key(key, repeated: repeated), at: now) }
        return effects
    }

    /// Keeps filter, focus and selection; a vanished selection moves to the same row (AS12).
    private mutating func refreshed(_ items: [FileItem]) -> [Effect] {
        let row = selectedRow
        let wanted = selectedNames
        self.items = items
        setFilter(filter)
        guard !wanted.isEmpty else { return [] }
        selection = items.filter { wanted.contains($0.name) }.map(\.url)
        if selection.isEmpty, let row, !visibleRows.isEmpty {
            selection = [items[visibleRows[min(row, visibleRows.count - 1)]].url]
        }
        return []
    }

    /// No permission still shows the directory (R12); a vanished one is left, or climbed out of (AS13).
    private mutating func failed(_ error: ListingError, _ url: URL, _ move: Move, _ now: ContinuousClock.Instant) -> [Effect] {
        switch error {
        case .noPermission:
            queue = []
            denied = true
            if move == .refresh { items = []; setFilter(filter); selection = []; return [] }
            return complete(url, move, [], now)
        case .notFound, .notADirectory:
            if move == .refresh || move == .recover, url.path != "/" {
                return start(url.deletingLastPathComponent(), .recover)
            }
            fallthrough
        case .cancelled:
            queue = []
            if move != .refresh { focus = .filter }
            return error == .cancelled ? [] : [.message("\(url.lastPathComponent) does not exist")]
        }
    }

    // MARK: Helpers

    /// Selects and reveals `name`. A dot-name under an empty filter sets the filter to `.` so it shows;
    /// a name a typed filter hides is not selected, and neither is its neighbor, so it never becomes a command target.
    private mutating func reveal(_ name: String?) -> [Effect] {
        guard let name, items.contains(where: { $0.name == name }) else { return [] }
        if filter.isEmpty, name.hasPrefix(".") { setFilter(".") }
        guard let row = visibleRows.first(where: { items[$0].name == name }) else {
            selection = []
            focus = .filter
            return []
        }
        selection = [items[row].url]
        focus = .list
        return [.scrollTo(items[row].url)]
    }

    /// Names within one directory are unique, and hashing them is about four times cheaper than hashing URLs (KTD21).
    private var selectedNames: Set<String> { Set(selection.map(\.lastPathComponent)) }

    private var selectedRow: Int? {
        guard !selection.isEmpty else { return nil }
        let wanted = selectedNames
        return visibleRows.firstIndex { wanted.contains(items[$0].name) }
    }

    /// The listed item at `url`.
    public func item(_ url: URL) -> FileItem? { items.first { $0.url == url } }

    private mutating func setFilter(_ text: String) {
        filter = text
        visibleRows = ItemFilter.visibleIndices(in: items, filter: text)
    }
}
