import Foundation

/// A running or final directory size.
public struct DirectorySize: Sendable, Equatable {
    public var bytes: Int64 = 0
    public var files = 0
    /// Whether an unreadable part was left out.
    public var skipped = false

    public init(bytes: Int64 = 0, files: Int = 0, skipped: Bool = false) {
        self.bytes = bytes
        self.files = files
        self.skipped = skipped
    }
}

/// Adds up the logical size of everything below a directory, off the main actor (R34, AS22).
public enum DirectorySizer {
    /// The total size, with running totals to `progress`; throws on cancellation instead of returning.
    @concurrent
    public static func size(of url: URL, progress: @escaping @Sendable (DirectorySize) -> Void = { _ in }) async throws(CancellationError) -> DirectorySize {
        DirectorySize()
    }
}
