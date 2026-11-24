import Foundation

/// Display text per column (R7, AS8, AS11).
public struct ItemFormatter: Sendable {
    public init(timeZone: TimeZone = .current) {}

    /// Name with `/` for directories and `@` for symlinks.
    public func name(_ item: FileItem) -> String { "" }

    /// Modification date as `dd-MM-yyyy HH:mm`.
    public func date(_ item: FileItem) -> String { "" }

    /// Size in KB rounded up, empty for directory-like items and packages.
    public func size(_ item: FileItem) -> String { "" }
}
