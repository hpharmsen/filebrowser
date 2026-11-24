import Darwin
import Foundation
import Testing
@testable import FilebrowserCore

/// The names in a directory, sorted.
private func names(_ dir: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
}

/// The permission bits of an item, without following a symlink.
private func mode(_ url: URL) -> mode_t {
    var info = stat()
    lstat(url.path, &info)
    return info.st_mode & 0o7777
}

/// The entry names in a zip archive.
private func zipEntries(_ url: URL) throws -> [String] {
    let process = Process(), pipe = Pipe()
    process.executableURL = URL(filePath: "/usr/bin/zipinfo")
    process.arguments = ["-1", url.path]
    process.standardOutput = pipe
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init).filter { !$0.hasPrefix("__MACOSX") }.sorted()
}

@Suite struct FileOperationsTests {
    // MARK: Names

    @Test(arguments: ["", "   ", "a/b", "/", ".", ".."])
    func invalidNames(name: String) {
        #expect(throws: FileOperationError.invalidName) { try FileOperations.validate(name) }
    }

    @Test(arguments: ["a", "a b.txt", ".hidden", "...", " a "])
    func validNames(name: String) throws {
        try FileOperations.validate(name)
    }

    // MARK: New folder, new file (R28, AS4)

    @Test func createDirectory() throws {
        let tmp = try TempDir()
        let made = try FileOperations.createDirectory(named: "nieuw", in: tmp.url)
        #expect(made.lastPathComponent == "nieuw")
        #expect(try FileItem(url: made).kind == .directory)
    }

    @Test func createDirectoryWithExistingNameFails() throws {
        let tmp = try TempDir()
        try tmp.file("bezet", bytes: 3)
        #expect(throws: FileOperationError.alreadyExists) { try FileOperations.createDirectory(named: "bezet", in: tmp.url) }
        #expect(try FileItem(url: tmp.url.appending(path: "bezet")).kind == .file)
    }

    @Test func createDirectoryWithSlashFails() throws {
        let tmp = try TempDir()
        #expect(throws: FileOperationError.invalidName) { try FileOperations.createDirectory(named: "a/b", in: tmp.url) }
        #expect(try names(tmp.url).isEmpty)
    }

    @Test func createFileIsEmptyAndExclusive() throws {
        let tmp = try TempDir()
        let made = try FileOperations.createFile(named: "leeg.txt", in: tmp.url)
        #expect(try FileItem(url: made).size == 0)
        try Data("inhoud".utf8).write(to: made)
        #expect(throws: FileOperationError.alreadyExists) { try FileOperations.createFile(named: "leeg.txt", in: tmp.url) }
        #expect(try Data(contentsOf: made) == Data("inhoud".utf8))
    }

    @Test func createInMissingDirectoryFails() throws {
        let tmp = try TempDir()
        let missing = tmp.url.appending(path: "weg")
        #expect(throws: FileOperationError.notFound) { try FileOperations.createFile(named: "a", in: missing) }
        #expect(throws: FileOperationError.notFound) { try FileOperations.createDirectory(named: "a", in: missing) }
    }

    // MARK: Rename (R35, AS18)

    @Test func rename() throws {
        let tmp = try TempDir()
        let old = try tmp.file("a.txt", bytes: 4)
        let new = try FileOperations.rename(old, to: "b.txt")
        #expect(new.path == tmp.url.appending(path: "b.txt").path)
        #expect(try names(tmp.url) == ["b.txt"])
    }

    @Test func renameToExistingNameFailsAndChangesNothing() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt", bytes: 4)
        try tmp.dir("map")
        #expect(throws: FileOperationError.alreadyExists) { try FileOperations.rename(file, to: "map") }
        #expect(try names(tmp.url) == ["a.txt", "map"])
        #expect(try FileItem(url: file).size == 4)
    }

    @Test func renameIsExclusiveWhenTargetAppearsLate() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt", bytes: 1)
        // The target appears after any check the UI did, right before the rename call.
        let late = try tmp.file("b.txt", bytes: 2)
        #expect(throws: FileOperationError.alreadyExists) { try FileOperations.rename(file, to: "b.txt") }
        #expect(try FileItem(url: file).size == 1)
        #expect(try FileItem(url: late).size == 2)
    }

    @Test func renameChangingOnlyCaseSucceeds() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt", bytes: 4)
        let new = try FileOperations.rename(file, to: "A.txt")
        #expect(new.lastPathComponent == "A.txt")
        #expect(try names(tmp.url) == ["A.txt"])
    }

    @Test func renameToInvalidNameFails() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt")
        for name in ["", " ", "x/y", ".."] {
            #expect(throws: FileOperationError.invalidName) { try FileOperations.rename(file, to: name) }
        }
        #expect(try names(tmp.url) == ["a.txt"])
    }

    // MARK: Trash (R31, AS17)

    @Test func trashMovesFileAndReturnsNewPlace() throws {
        let tmp = try TempDir()
        let file = try tmp.file("notes-\(UUID().uuidString).md", bytes: 5)
        let trashed = try FileOperations.trash(file)
        defer { try? FileManager.default.removeItem(at: trashed) }
        #expect(try names(tmp.url).isEmpty)
        #expect(FileManager.default.fileExists(atPath: trashed.path))
        #expect(trashed != file)
    }

    @Test func trashOnVolumeWithoutTrashGivesNoTrash() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt")
        #expect(throws: FileOperationError.noTrash) {
            try FileOperations.trash(file) { _ in throw CocoaError(.featureUnsupported) }
        }
        #expect(try names(tmp.url) == ["a.txt"])
    }

    @Test func trashWithPermissionErrorGivesOrdinaryError() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt")
        #expect(throws: FileOperationError.permissionDenied(file.path)) {
            try FileOperations.trash(file) { url in throw CocoaError(.fileWriteNoPermission, userInfo: [NSURLErrorKey: url]) }
        }
    }

    @Test func trashMissingItemGivesNotFound() throws {
        let tmp = try TempDir()
        #expect(throws: FileOperationError.notFound) { try FileOperations.trash(tmp.url.appending(path: "weg")) }
    }

    // MARK: Delete permanently (AS17)

    @Test func deletingSymlinkKeepsTarget() throws {
        let tmp = try TempDir()
        let target = try tmp.dir("doel")
        try tmp.file("doel/a.txt", bytes: 3)
        let link = try tmp.link("link", to: target.path)
        try FileOperations.deletePermanently(link)
        #expect(try names(tmp.url) == ["doel"])
        #expect(try names(target) == ["a.txt"])
    }

    @Test func deletingDirectoryRemovesItWithContents() throws {
        let tmp = try TempDir()
        try tmp.dir("map/sub")
        try tmp.file("map/sub/a.txt")
        try FileOperations.deletePermanently(tmp.url.appending(path: "map"))
        #expect(try names(tmp.url).isEmpty)
    }

    @Test func deletingMissingItemGivesNotFound() throws {
        let tmp = try TempDir()
        #expect(throws: FileOperationError.notFound) { try FileOperations.deletePermanently(tmp.url.appending(path: "weg")) }
    }

    // MARK: Symlink (R33, AS21)

    @Test func symlinkHasAbsoluteTarget() throws {
        // Covers AE8.
        let tmp = try TempDir()
        let tool = try tmp.file("tool", bytes: 1)
        try tmp.dir("bin")
        let link = try FileOperations.createSymlink(at: tmp.url.appending(path: "bin/tool").path, to: tool)
        #expect(link.path == tmp.url.appending(path: "bin/tool").path)
        let destination = try FileManager.default.destinationOfSymbolicLink(atPath: link.path)
        #expect(destination == tool.path)
        #expect(destination.hasPrefix("/"))
    }

    @Test func symlinkExpandsTilde() throws {
        let tmp = try TempDir()
        let tool = try tmp.file("tool")
        try tmp.dir("bin")
        let link = try FileOperations.createSymlink(at: "~/bin/tool", to: tool, completer: PathCompleter(home: tmp.url))
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: link.path) == tool.path)
    }

    @Test func symlinkNeverOverwrites() throws {
        let tmp = try TempDir()
        let tool = try tmp.file("tool")
        let existing = try tmp.file("bezet", bytes: 7)
        #expect(throws: FileOperationError.alreadyExists) { try FileOperations.createSymlink(at: existing.path, to: tool) }
        #expect(try FileItem(url: existing).kind == .file)
        #expect(try FileItem(url: existing).size == 7)
    }

    @Test func symlinkInMissingParentFails() throws {
        let tmp = try TempDir()
        let tool = try tmp.file("tool")
        #expect(throws: FileOperationError.notFound) {
            try FileOperations.createSymlink(at: tmp.url.appending(path: "weg/tool").path, to: tool)
        }
    }

    @Test func symlinkWithRelativeOrEmptyPathFails() throws {
        let tmp = try TempDir()
        let tool = try tmp.file("tool")
        for path in ["bin/tool", "", "   "] {
            #expect(throws: FileOperationError.invalidName) { try FileOperations.createSymlink(at: path, to: tool) }
        }
    }

    // MARK: Chmod (R32, AS20)

    @Test func setModeUserExecute() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.sh")
        chmod(file.path, 0o644)
        try FileOperations.setMode("u+x", on: [file], umask: 0o022)
        #expect(mode(file) == 0o744)
    }

    @Test func setModeOnDirectoryIsNotRecursive() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map")
        let child = try tmp.file("map/a.txt")
        chmod(dir.path, 0o755)
        chmod(child.path, 0o644)
        try FileOperations.setMode("700", on: [dir], umask: 0o022)
        #expect(mode(dir) == 0o700)
        #expect(mode(child) == 0o644)
    }

    @Test func setModeBareXUsesUmask() throws {
        let tmp = try TempDir()
        let files = try ["a", "b", "c"].map { try tmp.file($0) }
        files.forEach { chmod($0.path, 0o600) }
        try FileOperations.setMode("+x", on: files, umask: 0o077)
        #expect(files.map(mode) == [0o700, 0o700, 0o700])
    }

    @Test func setModeOnThreeFilesContinuesPastFailure() throws {
        let tmp = try TempDir()
        let a = try tmp.file("a"), c = try tmp.file("c")
        [a, c].forEach { chmod($0.path, 0o644) }
        let locked = URL(filePath: "/etc/hosts")  // owned by root: chmod gives EPERM
        let before = mode(locked)
        #expect(throws: FileOperationError.permissionDenied(locked.path)) {
            try FileOperations.setMode("+x", on: [a, locked, c], umask: 0o022)
        }
        #expect(mode(a) == 0o755)
        #expect(mode(c) == 0o755)
        #expect(mode(locked) == before)
    }

    @Test func setModeWithInvalidInputChangesNothing() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a")
        chmod(file.path, 0o644)
        #expect(throws: FileOperationError.invalidMode) { try FileOperations.setMode("u+q", on: [file], umask: 0o022) }
        #expect(mode(file) == 0o644)
    }

    @Test func setModeOnMissingItemFails() throws {
        let tmp = try TempDir()
        let missing = tmp.url.appending(path: "weg")
        #expect(throws: FileOperationError.notFound) { try FileOperations.setMode("+x", on: [missing], umask: 0o022) }
    }

    // MARK: Compress (R38, AS19)

    @Test func compressFileTwice() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt", bytes: 10)
        let zip = try FileOperations.compress([file])
        #expect(zip.path == tmp.url.appending(path: "a.txt.zip").path)
        #expect(try zipEntries(zip) == ["a.txt"])
        let second = try FileOperations.compress([file])
        #expect(second.lastPathComponent == "a.txt 2.zip")
        #expect(try names(tmp.url) == ["a.txt", "a.txt 2.zip", "a.txt.zip"])
    }

    @Test func compressDirectory() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("proj")
        try tmp.file("proj/main.swift", bytes: 3)
        let zip = try FileOperations.compress([dir])
        #expect(zip.lastPathComponent == "proj.zip")
        #expect(try zipEntries(zip) == ["proj/", "proj/main.swift"])
        #expect(try names(tmp.url) == ["proj", "proj.zip"])
    }

    @Test func compressThreeItemsTwice() throws {
        let tmp = try TempDir()
        let items = [try tmp.file("a.txt", bytes: 1), try tmp.file("b.txt", bytes: 2), try tmp.dir("proj")]
        try tmp.file("proj/c.txt")
        let zip = try FileOperations.compress(items)
        #expect(zip.lastPathComponent == "Archive.zip")
        #expect(try zipEntries(zip) == ["a.txt", "b.txt", "proj/", "proj/c.txt"])
        let second = try FileOperations.compress(items)
        #expect(second.lastPathComponent == "Archive 2.zip")
        #expect(try names(tmp.url) == ["Archive 2.zip", "Archive.zip", "a.txt", "b.txt", "proj"])
    }

    @Test func compressWithFailingDittoLeavesNothing() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt", bytes: 10)
        #expect(throws: FileOperationError.self) { try FileOperations.compress([file], ditto: "/usr/bin/false") }
        #expect(try names(tmp.url) == ["a.txt"])
        let items = [file, try tmp.file("b.txt")]
        #expect(throws: FileOperationError.self) { try FileOperations.compress(items, ditto: "/usr/bin/false") }
        #expect(try names(tmp.url) == ["a.txt", "b.txt"])
    }
}
