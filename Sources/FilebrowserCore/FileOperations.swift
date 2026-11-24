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

    /// The process umask, read once (reading it means setting it, so not per call).
    public static let processUmask: mode_t = {
        let mask = Darwin.umask(0o022)
        Darwin.umask(mask)
        return mask
    }()

    /// Throws `invalidName` for an empty, blank, `.` or `..` name or one containing `/`.
    public static func validate(_ name: String) throws(FileOperationError) {
        guard !name.allSatisfy(\.isWhitespace), !name.contains("/"), name != ".", name != ".." else { throw .invalidName }
    }

    /// Creates a directory named `name` in `directory`.
    public static func createDirectory(named name: String, in directory: URL) throws(FileOperationError) -> URL {
        try validate(name)
        let url = directory.appending(path: name)
        guard mkdir(url.path, 0o777) == 0 else { throw fail(errno, url.path) }
        return url
    }

    /// Creates an empty file named `name` in `directory`, never replacing an existing item.
    public static func createFile(named name: String, in directory: URL) throws(FileOperationError) -> URL {
        try validate(name)
        let url = directory.appending(path: name)
        let fd = open(url.path, O_WRONLY | O_CREAT | O_EXCL, 0o666)
        guard fd >= 0 else { throw fail(errno, url.path) }
        close(fd)
        return url
    }

    /// Renames an item in place without ever overwriting another item.
    public static func rename(_ url: URL, to name: String) throws(FileOperationError) -> URL {
        try validate(name)
        let target = url.deletingLastPathComponent().appending(path: name)
        // A case-only change on a case-insensitive volume finds the item itself at the target: a plain rename is safe.
        var from = stat(), to = stat()
        let sameItem = lstat(url.path, &from) == 0 && lstat(target.path, &to) == 0
            && from.st_dev == to.st_dev && from.st_ino == to.st_ino
            && name.caseInsensitiveCompare(url.lastPathComponent) == .orderedSame
        let result = sameItem ? Darwin.rename(url.path, target.path) : renamex_np(url.path, target.path, UInt32(RENAME_EXCL))
        guard result == 0 else { throw fail(errno, url.path) }
        return target
    }

    /// The system trash via `FileManager.trashItem`.
    public static let systemTrash: Trasher = { url in
        var landed: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &landed)
        guard let landed else { throw CocoaError(.fileWriteUnknown) }
        return landed as URL
    }

    /// Moves an item to the trash and returns its new place; `noTrash` when the volume has none.
    public static func trash(_ url: URL, using trasher: Trasher = systemTrash) throws(FileOperationError) -> URL {
        do { return try trasher(url) } catch { throw failure(error, url.path) }
    }

    /// Removes an item for good; a symlink is removed itself, never its target.
    public static func deletePermanently(_ url: URL) throws(FileOperationError) {
        do { try FileManager.default.removeItem(at: url) } catch { throw failure(error, url.path) }
    }

    /// Creates an absolute symlink at the typed `path` pointing to `target`, never overwriting.
    public static func createSymlink(at path: String, to target: URL, completer: PathCompleter = PathCompleter()) throws(FileOperationError) -> URL {
        let expanded = completer.expand(path)
        guard expanded.hasPrefix("/") else { throw .invalidName }
        guard symlink(target.standardizedFileURL.path, expanded) == 0 else { throw fail(errno, expanded) }
        return URL(filePath: expanded)
    }

    /// Applies chmod input to each item; the others go on when one fails, and the error is the first failure.
    public static func setMode(_ text: String, on urls: [URL], umask: mode_t = processUmask) throws(FileOperationError) {
        guard (try? ChmodParser.apply(text, to: 0, umask: umask)) != nil else { throw .invalidMode }
        var first: FileOperationError?
        for url in urls {
            var info = stat()
            guard stat(url.path, &info) == 0,
                  let mode = try? ChmodParser.apply(text, to: info.st_mode & 0o7777, umask: umask, isDirectory: info.st_mode & S_IFMT == S_IFDIR),
                  chmod(url.path, mode) == 0
            else { first = first ?? fail(errno, url.path); continue }
        }
        if let first { throw first }
    }

    /// Zips the items into a Finder-named archive next to them and returns it.
    public static func compress(_ urls: [URL], ditto: String = "/usr/bin/ditto") throws(FileOperationError) -> URL {
        assert(!urls.isEmpty, "compress needs at least one item")
        let directory = urls[0].deletingLastPathComponent()
        let temp = directory.appending(path: ".filebrowser-\(UUID().uuidString).zip")
        defer { unlink(temp.path) }  // a half archive, or nothing once placed
        if urls.count == 1 {
            // --keepParent puts a directory's own name in the archive; on a file it would add the enclosing directory.
            var info = stat()
            let keepParent = lstat(urls[0].path, &info) == 0 && info.st_mode & S_IFMT == S_IFDIR
            try run(ditto, ["-c", "-k", "--sequesterRsrc"] + (keepParent ? ["--keepParent"] : []) + [urls[0].path, temp.path])
        } else {
            // ditto takes one source: clone the items into a staging directory on the same volume and zip its contents.
            let fm = FileManager.default
            let staging: URL
            do { staging = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: directory, create: true) }
            catch { throw failure(error, directory.path) }
            defer { try? fm.removeItem(at: staging) }
            for url in urls {
                do { try fm.copyItem(at: url, to: staging.appending(path: url.lastPathComponent)) } catch { throw failure(error, url.path) }
            }
            try run(ditto, ["-c", "-k", "--sequesterRsrc", staging.path, temp.path])
        }
        return try placeUnderFreeName(temp, in: directory) { CopyNaming.archive(urls.map(\.lastPathComponent), isTaken: $0) }
    }

    /// Runs a tool and throws unless it exits with status 0.
    private static func run(_ tool: String, _ arguments: [String]) throws(FileOperationError) {
        let process = Process()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        do { try process.run() } catch { throw .underlying("\(tool): \(error.localizedDescription)") }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw .underlying("\(tool) exited with status \(process.terminationStatus)") }
    }

    /// Renames without overwriting.
    static func renameExclusive(_ from: URL, to: URL) throws(FileOperationError) {
        guard renamex_np(from.path, to.path, UInt32(RENAME_EXCL)) == 0 else { throw fail(errno, to.path) }
    }

    /// Renames `item` into `directory` under the first free name, again when that name was taken meanwhile.
    static func placeUnderFreeName(_ item: URL, in directory: URL, _ freeName: ((String) -> Bool) -> String) throws(FileOperationError) -> URL {
        while true {
            let url = directory.appending(path: freeName { exists(directory.appending(path: $0).path) })
            do throws(FileOperationError) {
                try renameExclusive(item, to: url)
                return url
            } catch .alreadyExists { continue }
        }
    }

    /// Whether anything, a broken symlink included, sits at `path`.
    static func exists(_ path: String) -> Bool {
        var info = stat()
        return lstat(path, &info) == 0
    }

    /// The error for a failed system call on `path`.
    static func fail(_ code: Int32, _ path: String) -> FileOperationError {
        switch code {
        case EEXIST, ENOTEMPTY: .alreadyExists
        case ENOENT, ENOTDIR: .notFound
        case EACCES, EPERM: .permissionDenied(path)
        default: .underlying("\(path): \(String(cString: strerror(code)))")
        }
    }

    /// The error for a failed Foundation call on `path`.
    private static func failure(_ error: Error, _ path: String) -> FileOperationError {
        let error = error as NSError
        if error.domain == NSCocoaErrorDomain {
            switch error.code {
            case NSFeatureUnsupportedError: return .noTrash
            case NSFileNoSuchFileError, NSFileReadNoSuchFileError: return .notFound
            case NSFileWriteNoPermissionError, NSFileReadNoPermissionError: return .permissionDenied(path)
            case NSFileWriteFileExistsError: return .alreadyExists
            default: break
            }
        }
        let posix = error.domain == NSPOSIXErrorDomain ? error : error.userInfo[NSUnderlyingErrorKey] as? NSError
        if let posix, posix.domain == NSPOSIXErrorDomain { return fail(Int32(posix.code), path) }
        return .underlying(error.localizedDescription)
    }
}
