import Foundation

/// Why a directory could not be listed (R12).
public enum ListingError: Error, Sendable, Hashable {
    case noPermission, notFound, notADirectory, cancelled
}

/// Reads a directory into sorted items, off the main actor and cancellable (KTD5, KTD21).
public enum DirectoryLister {
    @concurrent
    public static func list(_ url: URL, order: ItemSortOrder = ItemSortOrder()) async throws(ListingError) -> [FileItem] {
        []
    }
}
