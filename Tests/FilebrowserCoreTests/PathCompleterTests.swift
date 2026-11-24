import Foundation
import Testing
@testable import FilebrowserCore

@Suite final class PathCompleterTests {
    /// Keeps each temporary home alive until the test ends.
    var homes: [TempDir] = []

    /// A temporary home with the given directories and files.
    func home(dirs: [String] = [], files: [String] = []) throws -> (TempDir, PathCompleter) {
        let tmp = try TempDir()
        homes.append(tmp)
        for name in dirs { try tmp.dir(name) }
        for name in files { try tmp.file(name) }
        return (tmp, PathCompleter(home: tmp.url))
    }

    @Test func singleDirectoryGetsSlash() throws {
        let (_, pc) = try home(dirs: ["proj"])
        #expect(pc.complete("~/pr") == "~/proj/")
    }

    @Test func ambiguousWithoutLongerPrefixStays() throws {
        let (_, pc) = try home(dirs: ["Pictures", "Public"])
        #expect(pc.complete("~/P") == "~/P")
    }

    @Test func completesToLongestSharedPrefix() throws {
        let (_, pc) = try home(dirs: ["Pictures", "Pixels"])
        #expect(pc.complete("~/Pi") == "~/Pi")
        let (_, pc2) = try home(dirs: ["Pictures", "Picasso"])
        #expect(pc2.complete("~/Pi") == "~/Pic")
    }

    @Test func tildeExpandsToHome() throws {
        let (tmp, pc) = try home()
        #expect(pc.expand("~") == tmp.url.path)
        #expect(pc.expand("~/a/b") == tmp.url.path + "/a/b")
        #expect(pc.expand("/usr/bin") == "/usr/bin")
        #expect(pc.expand("") == "")
    }

    @Test func bareTildeCompletesToHomeAndTildeSlashStays() throws {
        let (_, pc) = try home(dirs: ["proj", "Music"])
        #expect(pc.complete("~") == "~/")
        #expect(pc.complete("~/") == "~/")
    }

    @Test func matchesCaseInsensitivelyAndTakesDiskSpelling() throws {
        let (_, pc) = try home(dirs: ["Projects"])
        #expect(pc.complete("~/pro") == "~/Projects/")
        let (_, pc2) = try home(dirs: ["Pictures", "Picasso"])
        #expect(pc2.complete("~/pi") == "~/Pic")
    }

    @Test func singleFileGetsNoSlash() throws {
        let (_, pc) = try home(files: ["notes.txt"])
        #expect(pc.complete("~/no") == "~/notes.txt")
    }

    @Test func symlinkToDirectoryGetsSlash() throws {
        let (tmp, pc) = try home(dirs: ["target"])
        try tmp.link("snelkoppeling", to: "target")
        #expect(pc.complete("~/sn") == "~/snelkoppeling/")
    }

    @Test func missingParentOrNoMatchStaysUnchanged() throws {
        let (_, pc) = try home(dirs: ["proj"])
        #expect(pc.complete("~/nope/x") == "~/nope/x")
        #expect(pc.complete("~/zz") == "~/zz")
        #expect(pc.complete("") == "")
        #expect(pc.complete("relatief") == "relatief")
    }

    @Test func absolutePathCompletesAndKeepsPrefix() throws {
        let (tmp, pc) = try home(dirs: ["proj"])
        #expect(pc.complete(tmp.url.path + "/pr") == tmp.url.path + "/proj/")
    }

    @Test func nestedTildePathCompletes() throws {
        let (tmp, pc) = try home(dirs: ["proj"])
        try tmp.dir("proj/filebrowser")
        #expect(pc.complete("~/proj/fi") == "~/proj/filebrowser/")
    }

    @Test func hiddenNamesOnlyAfterDot() throws {
        let (_, pc) = try home(dirs: ["zeta", ".claude"], files: [".zshrc"])
        #expect(pc.complete("~/z") == "~/zeta/")
        #expect(pc.complete("~/.z") == "~/.zshrc")
        #expect(pc.complete("~/.c") == "~/.claude/")
        let (_, pc2) = try home(dirs: ["proj", ".claude"])
        #expect(pc2.complete("~/") == "~/proj/")
    }
}
