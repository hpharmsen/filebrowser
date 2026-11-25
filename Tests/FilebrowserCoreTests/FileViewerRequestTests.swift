import Foundation
import Testing
@testable import FilebrowserCore

@Suite struct FileViewerRequestTests {
    /// Paths ending in `/` are directories, paths containing `missing` do not exist, the rest are items.
    func windows(_ paths: [String]) -> [(String, String?)] {
        let urls = paths.map { URL(filePath: $0) }
        let kinds = Dictionary(zip(urls, paths.map { path -> FileViewerRequest.Kind in
            path.contains("missing") ? .missing : path.hasSuffix("/") ? .directory : .item
        }), uniquingKeysWith: { a, _ in a })
        return FileViewerRequest.windows(for: urls) { kinds[$0]! }.map { ($0.directory.path, $0.select) }
    }

    @Test func directoryOpensItself() {
        #expect(windows(["/Users/hp/proj/"]).elementsEqual([("/Users/hp/proj", nil)], by: ==))
    }

    @Test func fileOpensItsDirectoryWithFileSelected() {
        #expect(windows(["/Users/hp/proj/notes.md"]).elementsEqual([("/Users/hp/proj", "notes.md")], by: ==))
    }

    @Test func packageIsSelectedInItsDirectory() {
        #expect(windows(["/Applications/Safari.app"]).elementsEqual([("/Applications", "Safari.app")], by: ==))
    }

    @Test func rootOpensWithoutSelection() {
        #expect(windows(["/"]).elementsEqual([("/", nil)], by: ==))
    }

    @Test func itemsInTwoDirectoriesGiveTwoWindowsInOrder() {
        let result = windows(["/Users/hp/proj/a.txt", "/Users/hp/proj/b.txt", "/Users/hp/Downloads/c.pdf"])
        #expect(result.elementsEqual([("/Users/hp/proj", "a.txt"), ("/Users/hp/Downloads", "c.pdf")], by: ==))
    }

    @Test func directoryAndFileInItShareOneWindowWithFileSelected() {
        #expect(windows(["/Users/hp/proj/", "/Users/hp/proj/a.txt"]).elementsEqual([("/Users/hp/proj", "a.txt")], by: ==))
    }

    @Test func pathsAreStandardizedBeforeGrouping() {
        #expect(windows(["/Users/hp/proj/", "/Users/hp/proj/../proj/a.txt"]).elementsEqual([("/Users/hp/proj", "a.txt")], by: ==))
    }

    @Test func missingPathIsDropped() {
        #expect(windows(["/Users/hp/missing.txt", "/Users/hp/proj/a.txt"]).elementsEqual([("/Users/hp/proj", "a.txt")], by: ==))
        #expect(windows(["/Users/hp/missing.txt"]).isEmpty)
    }

    @Test func noURLsGiveNoWindows() {
        #expect(windows([]).isEmpty)
    }

    /// The lookup says directory for a symlink to one; the window keeps the symlink's own path (AS7).
    @Test func symlinkToDirectoryKeepsLogicalPath() {
        #expect(windows(["/Users/hp/link-to-proj/"]).elementsEqual([("/Users/hp/link-to-proj", nil)], by: ==))
    }

    /// The real lookup follows symlinks and treats packages and broken links as items.
    @Test func kindOfRealPaths() throws {
        let tmp = try TempDir()
        let map = try tmp.dir("map")
        typealias Kind = FileViewerRequest.Kind
        #expect(Kind(of: map) == .directory)
        #expect(Kind(of: try tmp.link("naar-map", to: map.path)) == .directory)
        #expect(Kind(of: try tmp.file("a.txt")) == .item)
        #expect(Kind(of: try tmp.dir("Tool.app")) == .item)
        #expect(Kind(of: try tmp.link("kapot", to: "/nergens")) == .item)
        #expect(Kind(of: tmp.url.appending(path: "weg")) == .missing)
    }
}
