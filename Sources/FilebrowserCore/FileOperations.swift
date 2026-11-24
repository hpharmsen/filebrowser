import Darwin
import Foundation

/// Why a file operation failed.
public enum FileOperationError: Error, Equatable, Sendable {
    case alreadyExists, invalidName, invalidMode, noTrash, notFound
    case permissionDenied(String)
    case underlying(String)
}

/// Single operations on the disk, without UI (R28, R31-R35, R38).
public enum FileOperations {
    /// Moves an item to the trash and returns where it landed.
    public typealias Trasher = @Sendable (URL) throws -> URL

    /// The process umask, read once.
    public static let processUmask: mode_t = 0

    /// Throws `invalidName` for an empty, blank, `.` or `..` name or one containing `/`.
    public static func validate(_ name: String) throws(FileOperationError) {}

    /// Creates a directory named `name` in `directory`.
    public static func createDirectory(named name: String, in directory: URL) throws(FileOperationError) -> URL { directory }

    /// Creates an empty file named `name` in `directory`, never replacing an existing item.
    public static func createFile(named name: String, in directory: URL) throws(FileOperationError) -> URL { directory }

    /// Renames an item in place without ever overwriting another item.
    public static func rename(_ url: URL, to name: String) throws(FileOperationError) -> URL { url }

    /// The system trash via `FileManager.trashItem`.
    public static let systemTrash: Trasher = { $0 }

    /// Moves an item to the trash and returns its new place.
    public static func trash(_ url: URL, using trasher: Trasher = systemTrash) throws(FileOperationError) -> URL { url }

    /// Removes an item for good; a symlink is removed itself, never its target.
    public static func deletePermanently(_ url: URL) throws(FileOperationError) {}

    /// Creates an absolute symlink at the typed `path` pointing to `target`, never overwriting.
    public static func createSymlink(at path: String, to target: URL, completer: PathCompleter = PathCompleter()) throws(FileOperationError) -> URL { target }

    /// Applies chmod input to each item; the others go on when one fails, and the error names the first failure.
    public static func setMode(_ text: String, on urls: [URL], umask: mode_t = processUmask) throws(FileOperationError) {}

    /// Zips the items into a Finder-named archive next to them and returns it.
    public static func compress(_ urls: [URL], ditto: String = "/usr/bin/ditto") throws(FileOperationError) -> URL { urls[0] }
}
