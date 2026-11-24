import Foundation
import Testing
@testable import FilebrowserCore

/// Temporary directory that is removed when the test ends.
final class TempDir {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "fbtest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func file(_ name: String, bytes: Int = 0) throws -> URL {
        let target = url.appending(path: name)
        try Data(count: bytes).write(to: target)
        return target
    }

    @discardableResult
    func dir(_ name: String) throws -> URL {
        let target = url.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        return target
    }

    @discardableResult
    func link(_ name: String, to destination: String) throws -> URL {
        let target = url.appending(path: name)
        try FileManager.default.createSymbolicLink(atPath: target.path, withDestinationPath: destination)
        return target
    }
}

@Suite struct FileItemTests {
    @Test func kindOfDirectoryFilePackageAndBrokenLink() throws {
        let tmp = try TempDir()
        let item = { (url: URL) in try FileItem(url: url) }
        #expect(try item(tmp.dir("map")).kind == .directory)
        #expect(try item(tmp.file("a.txt")).kind == .file)
        #expect(try item(tmp.dir("Tool.app")).kind == .package)
        #expect(try item(tmp.link("kapot", to: "/bestaat/niet")).kind == .brokenSymlink)
    }

    @Test func kindOfSymlinks() throws {
        let tmp = try TempDir()
        try tmp.dir("map")
        try tmp.file("a.txt")
        #expect(try FileItem(url: tmp.link("naar-map", to: "map")).kind == .symlinkToDirectory)
        #expect(try FileItem(url: tmp.link("naar-file", to: "a.txt")).kind == .symlinkToFile)
    }

    @Test func searchNameFoldsCaseAndDiacriticsFromNFD() throws {
        let nfd = "E\u{0301}clair.TXT"
        #expect(FileItem.searchName(for: nfd) == "eclair.txt")
    }

    @Test func sizeDateAndHiddenFlag() throws {
        let tmp = try TempDir()
        let item = try FileItem(url: tmp.file(".zshrc", bytes: 1234))
        #expect(item.size == 1234)
        #expect(item.isHidden)
        #expect(item.name == ".zshrc")
        #expect(abs(item.modified.timeIntervalSinceNow) < 60)
        #expect(try !FileItem(url: tmp.file("zichtbaar")).isHidden)
    }

    @Test func missingPathThrows() {
        #expect(throws: (any Error).self) { try FileItem(url: URL(filePath: "/bestaat/niet/echt")) }
    }
}
