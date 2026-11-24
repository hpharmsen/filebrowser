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
    /// The total size, with running totals to `progress` every 1,000 files or 0.1 s; throws on cancellation instead of returning.
    @concurrent
    public static func size(of url: URL, progress: @escaping @Sendable (DirectorySize) -> Void = { _ in }) async throws(CancellationError) -> DirectorySize {
        // Logical size (fileSize), as Finder's "size" shows it; allocated size would differ for clones and sparse files.
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey]
        var total = DirectorySize(), skipped = false
        let items = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys)) { _, _ in
            skipped = true
            return true
        }
        let clock = ContinuousClock()
        var reported = clock.now
        // The enumerator lists symlinks without following them; only regular files count.
        while let item = items?.nextObject() as? URL {
            if Task.isCancelled { throw CancellationError() }
            guard let values = try? item.resourceValues(forKeys: keys), values.isRegularFile == true else { continue }
            total.bytes += Int64(values.fileSize ?? 0)
            total.files += 1
            if total.files % 1_000 == 0 || clock.now - reported >= .milliseconds(100) {
                total.skipped = skipped
                progress(total)
                reported = clock.now
            }
        }
        if Task.isCancelled { throw CancellationError() }
        total.skipped = skipped
        return total
    }
}
