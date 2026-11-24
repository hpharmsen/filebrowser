import Foundation

/// Why a directory could not be listed (R12).
public enum ListingError: Error, Sendable, Hashable {
    case noPermission, notFound, notADirectory, cancelled

    /// Maps the POSIX cause behind a Foundation error; TCC denials arrive as EPERM.
    init(_ error: any Error) {
        let posix = ((error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError)?.code
        switch posix.map(Int32.init) {
        case EPERM, EACCES: self = .noPermission
        case ENOTDIR: self = .notADirectory
        default: self = .notFound
        }
    }
}

/// Reads a directory into sorted items, off the main actor and cancellable (KTD5, KTD21).
public enum DirectoryLister {
    @concurrent
    public static func list(_ url: URL, order: ItemSortOrder = ItemSortOrder()) async throws(ListingError) -> [FileItem] {
        // An async task has no autorelease pool of its own; without one the enumerated URLs outlive the listing.
        let items = try autoreleasepool { Result { () throws(ListingError) in try read(url) } }.get()
        let sorted = ItemSorter.sorted(items, by: order)
        if Task.isCancelled { throw .cancelled }
        return sorted
    }

    private static func read(_ url: URL) throws(ListingError) -> [FileItem] {
        let urls: [URL]
        do {
            urls = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: FileItem.resourceKeys, options: [])
        } catch { throw ListingError(error) }
        let keys = Set(FileItem.resourceKeys)
        var items: [FileItem] = []
        items.reserveCapacity(urls.count)
        for (index, url) in urls.enumerated() {
            if index % 1000 == 0, Task.isCancelled { throw .cancelled }
            // An item removed between listing and reading is simply skipped.
            guard let values = try? url.resourceValues(forKeys: keys) else { continue }
            // A fresh URL drops the enumerated URL's resource cache (KTD21).
            let fresh = URL(filePath: url.path, directoryHint: values.isDirectory == true ? .isDirectory : .notDirectory)
            items.append(FileItem(url: fresh, values: values))
        }
        return items
    }
}
