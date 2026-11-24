import Foundation
import Testing
@testable import FilebrowserCore

/// A planner that sees everything under `other` as a different volume.
private func planner(otherVolume other: URL? = nil) -> TransferPlanner {
    let prefix = other?.resolvingSymlinksInPath().path
    return TransferPlanner { url, follow in
        guard let id = TransferPlanner.systemIdentify(url, follow) else { return nil }
        guard let prefix, url.resolvingSymlinksInPath().path.hasPrefix(prefix) else { return id }
        return ItemIdentity(volume: id.volume &+ 1, file: id.file)
    }
}

/// The decisions for the sources.
private func decisions(_ planner: TransferPlanner, _ sources: [URL], _ destination: URL, _ request: TransferPlanner.Request) -> [TransferPlanner.Decision] {
    planner.plan(sources, into: destination, request: request).map(\.decision)
}

@Suite struct TransferPlannerTests {
    @Test func systemIdentifyUsesVolumeAndFileID() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), link = try tmp.link("l", to: "a.txt")
        let id = try #require(TransferPlanner.systemIdentify(file, false))
        #expect(TransferPlanner.systemIdentify(link, true) == id)
        #expect(TransferPlanner.systemIdentify(link, false) != id)
        #expect(TransferPlanner.systemIdentify(tmp.url.appending(path: "weg"), false) == nil)
    }

    // MARK: Drag (R42)

    @Test func dragWithinVolumeMoves() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("doel")
        #expect(decisions(planner(), [file], dir, .drag(option: false)) == [.move])
    }

    @Test func dragToOtherVolumeCopies() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("extern")
        #expect(decisions(planner(otherVolume: dir), [file], dir, .drag(option: false)) == [.copy])
    }

    @Test func dragWithOptionAlwaysCopies() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("doel"), other = try tmp.dir("extern")
        #expect(decisions(planner(), [file], dir, .drag(option: true)) == [.copy])
        #expect(decisions(planner(otherVolume: other), [file], other, .drag(option: true)) == [.copy])
    }

    // MARK: Paste (R39)

    @Test func pasteCopiesAndOptionPasteMoves() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("doel")
        #expect(decisions(planner(), [file], dir, .copy) == [.copy])
        #expect(decisions(planner(), [file], dir, .move) == [.move])
    }

    @Test func optionPasteToOtherVolumeMovesViaCopy() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("extern")
        #expect(decisions(planner(otherVolume: dir), [file], dir, .move) == [.moveAcrossVolumes])
        #expect(decisions(planner(otherVolume: dir), [file], dir, .copy) == [.copy])
    }

    // MARK: Own directory and subdirectory (AS14)

    @Test func pasteIntoSourceDirectoryDuplicates() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt"), dir = try tmp.dir("map")
        #expect(decisions(planner(), [file, dir], tmp.url, .copy) == [.duplicate, .duplicate])
        #expect(decisions(planner(), [file], tmp.url, .drag(option: true)) == [.duplicate])
    }

    @Test func moveIntoOwnDirectorySkips() throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt")
        #expect(decisions(planner(), [file], tmp.url, .move) == [.skip])
        #expect(decisions(planner(), [file], tmp.url, .drag(option: false)) == [.skip])
    }

    @Test(arguments: [TransferPlanner.Request.copy, .move, .drag(option: false), .drag(option: true)])
    func directoryIntoOwnSubdirectoryIsRefused(request: TransferPlanner.Request) throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map"), sub = try tmp.dir("map/sub/diep")
        #expect(decisions(planner(), [dir], sub, request) == [.refuse])
        #expect(decisions(planner(), [dir], dir, request) == [.refuse])
    }

    @Test func subdirectoryViaSymlinkIsRefused() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map")
        try tmp.dir("map/sub")
        let viaLink = try tmp.link("snelkoppeling", to: "map/sub")
        #expect(decisions(planner(), [dir], viaLink, .move) == [.refuse])
    }

    @Test func sameItemViaSymlinkSkipsMoveAndDuplicatesCopy() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map")
        let file = try tmp.file("map/a.txt")
        let alias = try tmp.link("alias", to: "map")
        #expect(decisions(planner(), [file], alias, .move) == [.skip])
        #expect(decisions(planner(), [alias.appending(path: "a.txt")], dir, .move) == [.skip])
        #expect(decisions(planner(), [file], alias, .copy) == [.duplicate])
    }

    @Test func symlinkToDirectoryMovesIntoThatDirectory() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map")
        let link = try tmp.link("naar-map", to: "map")
        #expect(decisions(planner(), [link], dir, .move) == [.move])
    }

    @Test func mixedSelectionGetsADecisionPerItem() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("map"), file = try tmp.file("a.txt"), inner = try tmp.file("map/b.txt")
        #expect(decisions(planner(), [dir, file, inner], dir, .move) == [.refuse, .move, .skip])
    }

    @Test func missingSourceIsStillPlanned() throws {
        let tmp = try TempDir()
        let dir = try tmp.dir("doel")
        #expect(decisions(planner(), [tmp.url.appending(path: "weg.txt")], dir, .copy) == [.copy])
    }

    // MARK: Replace guard (AS14)

    @Test func replacingADirectoryThatHoldsTheSourceIsRefused() throws {
        let tmp = try TempDir()
        let outer = try tmp.dir("x"), other = try tmp.dir("ander")
        try tmp.dir("x/y")
        let source = try tmp.file("x/y/z.txt")
        #expect(planner().contains(outer, source))
        #expect(planner().contains(source, source))
        #expect(!planner().contains(other, source))
    }

    @Test func replaceGuardSeesThroughSymlinkedPaths() throws {
        let tmp = try TempDir()
        let outer = try tmp.dir("x")
        try tmp.file("x/z.txt")
        let alias = try tmp.link("alias", to: "x")
        #expect(planner().contains(outer, alias.appending(path: "z.txt")))
        #expect(!planner().contains(alias, outer.appending(path: "z.txt")), "replacing the symlink itself leaves the source alone")
    }
}
