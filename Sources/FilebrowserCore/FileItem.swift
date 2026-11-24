import Foundation

/// One entry in a directory listing.
public struct FileItem: Sendable, Hashable {
    public enum Kind: Sendable, Hashable {
        case directory, file, package, symlinkToDirectory, symlinkToFile, brokenSymlink

        /// Sorts and navigates like a directory (R22, AS8).
        public var isDirectoryLike: Bool { self == .directory || self == .symlinkToDirectory }
    }

    /// The seven values read per item in one call (KTD15, KTD21).
    public static let resourceKeys: [URLResourceKey] = [
        .isDirectoryKey, .isPackageKey, .isSymbolicLinkKey, .contentModificationDateKey,
        .creationDateKey, .contentAccessDateKey, .fileSizeKey,
    ]

    public let url: URL
    public let name: String
    public let searchName: String
    public let kind: Kind
    public let modified: Date
    public let created: Date?
    public let accessed: Date?
    public let size: Int
    public var isHidden: Bool { name.hasPrefix(".") }

    /// Reads the item from disk; throws when it does not exist.
    public init(url: URL) throws {
        let values = try url.resourceValues(forKeys: Set(Self.resourceKeys))
        self.init(url: url, values: values)
    }

    /// Builds the item from values already fetched by a directory enumeration.
    public init(url: URL, values: URLResourceValues) {
        self.url = url
        name = url.lastPathComponent
        searchName = Self.searchName(for: name)
        modified = values.contentModificationDate ?? .distantPast
        created = values.creationDate
        accessed = values.contentAccessDate
        size = values.fileSize ?? 0
        kind = values.isSymbolicLink == true ? Self.linkKind(url) : Self.kind(values)
    }

    /// Case- and diacritic-insensitive, canonically composed form used for filtering.
    public static func searchName(for name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .precomposedStringWithCanonicalMapping
    }

    private static func kind(_ values: URLResourceValues) -> Kind {
        guard values.isDirectory == true else { return .file }
        return values.isPackage == true ? .package : .directory
    }

    /// Only symlinks pay for resolving their target.
    private static func linkKind(_ url: URL) -> Kind {
        guard let target = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]),
              FileManager.default.fileExists(atPath: url.path) else { return .brokenSymlink }
        return kind(target) == .directory ? .symlinkToDirectory : .symlinkToFile
    }
}
