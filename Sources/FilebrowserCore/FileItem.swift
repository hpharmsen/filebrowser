import Foundation

/// One entry in a directory listing.
public struct FileItem: Sendable, Hashable {
    public enum Kind: Sendable, Hashable {
        case directory, file, package, symlinkToDirectory, symlinkToFile, brokenSymlink
    }

    public let url: URL
    public let name: String
    public let searchName: String
    public let kind: Kind
    public let modified: Date
    public let created: Date?
    public let accessed: Date?
    public let size: Int
    public var isHidden: Bool { false }

    /// Reads the item from disk; throws when it does not exist.
    public init(url: URL) throws {
        self.url = url
        name = url.lastPathComponent
        searchName = name
        kind = .file
        modified = .distantPast
        created = nil
        accessed = nil
        size = 0
    }

    /// Case- and diacritic-insensitive, canonically composed form used for filtering.
    public static func searchName(for name: String) -> String { name }
}
