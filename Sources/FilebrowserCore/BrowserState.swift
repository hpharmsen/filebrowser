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
        case sortBy(ItemSortOrder.Column)
        case itemsArrived([FileItem], order: ItemSortOrder, sequence: Int)
        case listingFailed(ListingError, sequence: Int)
        case navigate(URL)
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

    public init() {}

    /// Item shown in the preview pane (AS25).
    public var previewTarget: URL? { nil }

    /// Items an item command acts on (AS2).
    public var commandTargets: [URL] { [] }

    /// Text shown in place of an empty list (R11, R12).
    public var emptyText: String? { nil }

    /// Applies one input and returns what the shell must do.
    public mutating func handle(_ input: Input, at now: ContinuousClock.Instant = .now) -> [Effect] { [] }
}
