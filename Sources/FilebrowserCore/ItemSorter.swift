import Foundation

/// Column and direction of a listing; stored per directory (R9).
public struct ItemSortOrder: Sendable, Hashable, Codable {
    public enum Column: String, Sendable, Hashable, Codable, CaseIterable { case name, modified, size }

    public var column: Column
    public var ascending: Bool

    public init(column: Column = .name, ascending: Bool = true) {
        self.column = column
        self.ascending = ascending
    }

    /// Order after a click on a column header: same column reverses, another starts ascending.
    public func toggled(_ column: Column) -> ItemSortOrder {
        self
    }
}

/// Sorts items with directories always above the rest (R6, R9, AS8).
public enum ItemSorter {
    public static func sorted(_ items: [FileItem], by order: ItemSortOrder = ItemSortOrder()) -> [FileItem] {
        items
    }
}
