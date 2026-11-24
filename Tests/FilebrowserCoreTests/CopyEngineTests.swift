import Darwin
import Foundation
import Synchronization
import Testing
@testable import FilebrowserCore

/// The names in a directory, sorted.
private func names(_ dir: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).sorted()
}

/// The text of a file, or nil when unreadable.
private func text(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }

/// Whether anything, a symlink included, sits at `url`.
private func exists(_ url: URL) -> Bool {
    var info = stat()
    return lstat(url.path, &info) == 0
}

/// The `lstat` of an item.
private func info(_ url: URL) -> stat {
    var info = stat()
    lstat(url.path, &info)
    return info
}

/// Every temporary item of the engine anywhere under `dir` (DoD: none may be left behind).
private func temporaries(_ dir: URL) -> [String] {
    let all = FileManager.default.enumerator(atPath: dir.path)?.allObjects as? [String] ?? []
    return all.filter { ($0 as NSString).lastPathComponent.hasPrefix(".filebrowser-") }
}

/// Runs a tool and fails unless it exits with 0.
private func tool(_ path: String, _ arguments: [String]) throws {
    let process = Process()
    process.executableURL = URL(filePath: path)
    process.arguments = arguments
    process.standardOutput = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { throw CocoaError(.fileWriteUnknown) }
}

/// A source directory, a destination directory and a private trash in one temporary directory.
private final class Bench {
    let tmp: TempDir, source: URL, destination: URL, trash: URL

    init() throws {
        tmp = try TempDir()
        source = try tmp.dir("bron")
        destination = try tmp.dir("doel")
        trash = try tmp.dir("prullenbak")
    }

    /// A trasher that moves items into the private trash, each in its own directory.
    var trasher: FileOperations.Trasher {
        let trash = trash
        return { url in
            let bin = trash.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: false)
            let target = bin.appending(path: url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: target)
            return target
        }
    }

    /// What landed in the trash, by name.
    func trashed() -> [String] { names(trash).flatMap { names(trash.appending(path: $0)) }.sorted() }

    /// The trashed item with this name.
    func trashed(_ name: String) -> URL? {
        names(trash).map { trash.appending(path: $0).appending(path: name) }.first(where: exists)
    }

    /// Writes text to a path relative to the bench, creating directories.
    @discardableResult
    func write(_ path: String, _ text: String = "inhoud") throws -> URL {
        let url = tmp.url.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
        return url
    }

    /// An engine using the private trash.
    func engine(clone: Bool = true, hasTrash: Bool = true, progress: @escaping @Sendable (CopyEngine.Progress) -> Void = { _ in }) -> CopyEngine {
        CopyEngine(clone: clone, trasher: trasher, hasTrash: { _ in hasTrash }, progress: progress)
    }

    /// Runs the engine in its own task, so cancelling from a callback cancels only that run.
    func run(_ engine: CopyEngine, _ sources: [URL], into destination: URL? = nil, request: TransferPlanner.Request = .copy,
             _ asker: Asker = Asker(.init(.stop))) async -> CopyEngine.Summary {
        let destination = destination ?? self.destination
        return await Task { await engine.run(sources, into: destination, request: request) { await asker.resolve($0) } }.value
    }

    /// No temporary item anywhere in the bench.
    func expectClean(sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(temporaries(tmp.url).isEmpty, sourceLocation: sourceLocation)
    }
}

/// Answers conflicts from a list (the last answer repeats) and remembers the questions.
private final class Asker: Sendable {
    private let answers: Mutex<[CopyEngine.Answer]>
    private let asked = Mutex<[CopyEngine.Conflict]>([])

    init(_ answers: CopyEngine.Answer...) { self.answers = Mutex(answers) }

    var conflicts: [CopyEngine.Conflict] { asked.withLock { $0 } }

    func resolve(_ conflict: CopyEngine.Conflict) async -> CopyEngine.Answer {
        asked.withLock { $0.append(conflict) }
        return answers.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
    }
}

/// Every progress report, in order.
private final class ProgressLog: Sendable {
    private let reports = Mutex<[CopyEngine.Progress]>([])
    var all: [CopyEngine.Progress] { reports.withLock { $0 } }
    func add(_ progress: CopyEngine.Progress) { reports.withLock { $0.append(progress) } }
}

/// Runs an action once, from whichever callback comes first.
private final class Once: Sendable {
    private let done = Mutex(false)
    func callAsFunction(_ action: () -> Void) {
        guard done.withLock({ let was = $0; $0 = true; return !was }) else { return }
        action()
    }
}

/// A small APFS disk image, mounted for the lifetime of the object, for cross-volume moves.
private final class Volume {
    let tmp: TempDir, url: URL

    init() throws {
        tmp = try TempDir()
        url = tmp.url.appending(path: "mnt")
        let image = tmp.url.appending(path: "x.dmg").path
        try tool("/usr/bin/hdiutil", ["create", "-quiet", "-size", "20m", "-fs", "APFS", "-volname", "FBTest", image])
        try tool("/usr/bin/hdiutil", ["attach", "-quiet", "-nobrowse", "-mountpoint", url.path, image])
    }

    deinit { try? tool("/usr/bin/hdiutil", ["detach", "-quiet", "-force", url.path]) }
}

/// The problems as `name: reason` lines.
private func overview(_ summary: CopyEngine.Summary) -> [String] {
    summary.problems.map { "\($0.source.lastPathComponent): \($0.reason)" }
}

@Suite struct CopyEngineTests {
    // MARK: Never overwrite unasked (KTD8)

    @Test(arguments: [true, false])
    func caseOnlyConflictAsksAndKeepsOriginalUntilReplace(clone: Bool) async throws {
        let bench = try Bench()
        let source = try bench.write("bron/a.txt", "nieuw"), original = try bench.write("doel/A.TXT", "oud")
        let skip = Asker(.init(.skip))
        let skipped = await bench.run(bench.engine(clone: clone), [source], skip)
        #expect(skip.conflicts.count == 1)
        #expect(text(original) == "oud")
        #expect(names(bench.destination) == ["A.TXT"])
        #expect(skipped.problems == [.init(source: source, reason: .skipped)])

        let replace = Asker(.init(.replace))
        _ = await bench.run(bench.engine(clone: clone), [source], replace)
        #expect(replace.conflicts.count == 1)
        #expect(text(bench.destination.appending(path: "a.txt")) == "nieuw")
        #expect(bench.trashed() == ["A.TXT"])
        #expect(text(source) == "nieuw")
        bench.expectClean()
    }

    @Test(arguments: [true, false])
    func finalNameAppearingDuringCopyIsNotOverwrittenAndAsksAgain(clone: Bool) async throws {
        let bench = try Bench()
        let source = try bench.write("bron/a.txt", "nieuw")
        let intruder = bench.destination.appending(path: "a.txt"), once = Once()
        let engine = bench.engine(clone: clone) { _ in once { try? Data("indringer".utf8).write(to: intruder) } }
        let asker = Asker(.init(.skip))
        let summary = await bench.run(engine, [source], asker)
        #expect(asker.conflicts.count == 1)
        #expect(text(intruder) == "indringer")
        #expect(names(bench.destination) == ["a.txt"])
        #expect(summary.problems == [.init(source: source, reason: .skipped)])
        bench.expectClean()
    }

    @Test func replaceFileTrashesOriginal() async throws {
        let bench = try Bench()
        let source = try bench.write("bron/a.txt", "nieuw")
        try bench.write("doel/a.txt", "oud")
        let summary = await bench.run(bench.engine(), [source], Asker(.init(.replace)))
        #expect(text(bench.destination.appending(path: "a.txt")) == "nieuw")
        #expect(bench.trashed("a.txt").flatMap(text) == "oud")
        #expect(summary.placed.map(\.lastPathComponent) == ["a.txt"])
        #expect(summary.problems.isEmpty)
        bench.expectClean()
    }

    @Test func replaceDirectoryReplacesAndDoesNotMerge() async throws {
        let bench = try Bench()
        try bench.write("bron/map/nieuw.txt")
        try bench.write("doel/map/alleen-oud.txt")
        _ = await bench.run(bench.engine(), [bench.source.appending(path: "map")], Asker(.init(.replace)))
        #expect(names(bench.destination.appending(path: "map")) == ["nieuw.txt"])
        #expect(bench.trashed("map").map(names) == ["alleen-oud.txt"])
        bench.expectClean()
    }

    @Test(arguments: [true, false])
    func replaceCancelledBeforePlacementLeavesDestinationAlone(clone: Bool) async throws {
        let bench = try Bench()
        let source = bench.source.appending(path: "groot")
        try Data(count: 40_000_000).write(to: source)
        let original = try bench.write("doel/groot", "oud")
        let engine = bench.engine(clone: clone) { _ in withUnsafeCurrentTask { $0?.cancel() } }
        let summary = await bench.run(engine, [source], Asker(.init(.replace)))
        #expect(summary.cancelled)
        #expect(text(original) == "oud")
        #expect(names(bench.destination) == ["groot"])
        #expect(bench.trashed().isEmpty)
        bench.expectClean()
    }

    @Test func replaceWithoutTrashSwapsAndSaysItIsPermanent() async throws {
        let bench = try Bench()
        let file = try bench.write("bron/a.txt", "nieuw")
        try bench.write("bron/map/nieuw.txt")
        try bench.write("doel/a.txt", "oud")
        try bench.write("doel/map/oud.txt")
        let asker = Asker(.init(.replace))
        let summary = await bench.run(bench.engine(hasTrash: false), [file, bench.source.appending(path: "map")], asker)
        #expect(asker.conflicts.map(\.replaceIsPermanent) == [true, true])
        #expect(text(bench.destination.appending(path: "a.txt")) == "nieuw")
        #expect(names(bench.destination.appending(path: "map")) == ["nieuw.txt"])
        #expect(names(bench.destination) == ["a.txt", "map"])
        #expect(bench.trashed().isEmpty)
        #expect(summary.problems.isEmpty)
        bench.expectClean()
    }

    @Test func conflictKnowsTrashAndRemainingItems() async throws {
        let bench = try Bench()
        let a = try bench.write("bron/a.txt"), b = try bench.write("bron/b.txt")
        try bench.write("doel/a.txt")
        let asker = Asker(.init(.skip))
        _ = await bench.run(bench.engine(), [a, b], asker)
        #expect(asker.conflicts.map(\.replaceIsPermanent) == [false])
        #expect(asker.conflicts.map(\.remaining) == [1])
        #expect(asker.conflicts.first?.source == a)
    }

    @Test func replacingADirectoryThatHoldsTheSourceIsRefused() async throws {
        let bench = try Bench()
        let kept = try bench.write("doel/x/x/f.txt", "blijft")
        let source = bench.destination.appending(path: "x/x")
        let summary = await bench.run(bench.engine(), [source], Asker(.init(.replace)))
        #expect(summary.problems == [.init(source: source, reason: .cannotReplace)])
        #expect(text(kept) == "blijft")
        #expect(bench.trashed().isEmpty)
        bench.expectClean()
    }

    // MARK: Conflict choices (AS15)

    @Test func skipLeavesDestination() async throws {
        let bench = try Bench()
        let source = try bench.write("bron/a.txt", "nieuw"), existing = try bench.write("doel/a.txt", "oud")
        let summary = await bench.run(bench.engine(), [source], Asker(.init(.skip)))
        #expect(text(existing) == "oud")
        #expect(summary.problems == [.init(source: source, reason: .skipped)])
        #expect(!summary.cancelled)
        bench.expectClean()
    }

    @Test func keepBothAddsANumberedName() async throws {
        let bench = try Bench()
        let source = try bench.write("bron/a.txt", "nieuw"), existing = try bench.write("doel/a.txt", "oud")
        let summary = await bench.run(bench.engine(), [source], Asker(.init(.keepBoth)))
        #expect(names(bench.destination) == ["a 2.txt", "a.txt"])
        #expect(text(existing) == "oud")
        #expect(text(bench.destination.appending(path: "a 2.txt")) == "nieuw")
        #expect(summary.placed.map(\.lastPathComponent) == ["a 2.txt"])
        bench.expectClean()
    }

    @Test func stopEndsTheRunAndKeepsEarlierItems() async throws {
        let bench = try Bench()
        let sources = try ["a.txt", "b.txt", "c.txt"].map { try bench.write("bron/\($0)", "nieuw") }
        try bench.write("doel/b.txt", "oud")
        let summary = await bench.run(bench.engine(), sources, Asker(.init(.stop)))
        #expect(summary.cancelled)
        #expect(names(bench.destination) == ["a.txt", "b.txt"])
        #expect(text(bench.destination.appending(path: "b.txt")) == "oud")
        bench.expectClean()
    }

    @Test func forAllDoesNotAskAgain() async throws {
        let bench = try Bench()
        let sources = try ["a.txt", "b.txt"].map { try bench.write("bron/\($0)", "nieuw") }
        try ["a.txt", "b.txt"].forEach { try bench.write("doel/\($0)", "oud") }
        let asker = Asker(.init(.skip, forAll: true), .init(.replace))
        let summary = await bench.run(bench.engine(), sources, asker)
        #expect(asker.conflicts.count == 1)
        #expect(["a.txt", "b.txt"].map { text(bench.destination.appending(path: $0)) } == ["oud", "oud"])
        #expect(summary.problems.map(\.reason) == [.skipped, .skipped])
        bench.expectClean()
    }

    // MARK: Moving

    @Test func moveWithinVolumeRenamesAndNeverOverwrites() async throws {
        let bench = try Bench()
        let file = try bench.write("bron/a.txt", "nieuw"), dir = bench.source.appending(path: "map")
        try bench.write("bron/map/b.txt")
        let summary = await bench.run(bench.engine(), [file, dir], request: .move)
        #expect(names(bench.source).isEmpty)
        #expect(names(bench.destination) == ["a.txt", "map"])
        #expect(names(bench.destination.appending(path: "map")) == ["b.txt"])
        #expect(summary.placed.count == 2)

        let again = try bench.write("bron/a.txt", "tweede")
        let skipped = await bench.run(bench.engine(), [again], request: .move, Asker(.init(.skip)))
        #expect(text(again) == "tweede")
        #expect(text(bench.destination.appending(path: "a.txt")) == "nieuw")
        #expect(skipped.problems.map(\.reason) == [.skipped])
        bench.expectClean()
    }

    @Test func moveIntoOwnSubdirectoryIsRefusedAndLeavesEverything() async throws {
        let bench = try Bench()
        try bench.write("bron/map/sub/a.txt")
        let dir = bench.source.appending(path: "map")
        let summary = await bench.run(bench.engine(), [dir], into: dir.appending(path: "sub"), request: .move)
        #expect(summary.problems == [.init(source: dir, reason: .refused)])
        #expect(names(dir.appending(path: "sub")) == ["a.txt"])
        bench.expectClean()
    }

    @Test func moveAcrossVolumesMovesEverything() async throws {
        let bench = try Bench(), volume = try Volume()
        let file = try bench.write("bron/a.txt", "los")
        try bench.write("bron/map/sub/b.txt", "diep")
        let summary = await bench.run(bench.engine(), [file, bench.source.appending(path: "map")], into: volume.url, request: .move)
        #expect(summary.problems.isEmpty)
        #expect(names(bench.source).isEmpty)
        #expect(text(volume.url.appending(path: "a.txt")) == "los")
        #expect(text(volume.url.appending(path: "map/sub/b.txt")) == "diep")
        #expect(temporaries(volume.url).isEmpty)
        bench.expectClean()
    }

    @Test func moveAcrossVolumesWithAnUnreadableFileKeepsTheWholeSource() async throws {
        let bench = try Bench(), volume = try Volume()
        try bench.write("bron/map/a.txt")
        try bench.write("bron/map/sub/b.txt")
        let locked = try bench.write("bron/map/locked")
        chmod(locked.path, 0)
        defer { chmod(locked.path, 0o644) }
        let dir = bench.source.appending(path: "map")
        let summary = await bench.run(bench.engine(), [dir], into: volume.url, request: .move)
        #expect(names(dir) == ["a.txt", "locked", "sub"])
        #expect(names(dir.appending(path: "sub")) == ["b.txt"])
        #expect(names(volume.url).filter { !$0.hasPrefix(".") }.isEmpty)
        #expect(temporaries(volume.url).isEmpty)
        #expect(summary.problems.map(\.source) == [dir])
        guard case .failed(.permissionDenied) = summary.problems.first?.reason else {
            Issue.record("expected permissionDenied, got \(overview(summary))")
            return
        }
        bench.expectClean()
    }

    @Test func moveAcrossVolumesKeepsAFileAddedDuringTheCopy() async throws {
        let bench = try Bench(), volume = try Volume()
        try bench.write("bron/map/a.txt")
        try bench.write("bron/map/b.txt")
        let late = bench.source.appending(path: "map/laat.txt"), once = Once()
        let engine = bench.engine { _ in once { try? Data("laat".utf8).write(to: late) } }
        let summary = await bench.run(engine, [bench.source.appending(path: "map")], into: volume.url, request: .move)
        #expect(summary.problems.isEmpty)
        #expect(text(late) == "laat")
        #expect(names(bench.source.appending(path: "map")) == ["laat.txt"])
        #expect(Set(names(volume.url.appending(path: "map"))).isSuperset(of: ["a.txt", "b.txt"]))
        #expect(temporaries(volume.url).isEmpty)
        bench.expectClean()
    }

    // MARK: Cancelling and progress (R44)

    @Test(arguments: [true, false])
    func cancelDuringALargeCopyRemovesOnlyTheTemporaryItem(clone: Bool) async throws {
        let bench = try Bench()
        let small = try bench.write("bron/klein.txt", "klein"), big = bench.source.appending(path: "groot")
        try Data(count: 40_000_000).write(to: big)
        let smallSize = Int64(info(small).st_size)
        let engine = bench.engine(clone: clone) { progress in
            if progress.completedBytes > smallSize { withUnsafeCurrentTask { $0?.cancel() } }
        }
        let summary = await bench.run(engine, [small, big])
        #expect(summary.cancelled)
        #expect(names(bench.destination) == ["klein.txt"])
        #expect(info(big).st_size == 40_000_000)
        bench.expectClean()
    }

    @Test(arguments: [true, false])
    func progressRunsUpToTheTotalAndEndsAtOneHundredPercent(clone: Bool) async throws {
        let bench = try Bench(), log = ProgressLog()
        let a = bench.source.appending(path: "a"), map = bench.source.appending(path: "map")
        try Data(count: 1_000).write(to: a)
        try bench.write("bron/map/b", String(repeating: "x", count: 300))
        try Data(count: 2_500_000).write(to: map.appending(path: "c"))
        _ = await bench.run(bench.engine(clone: clone) { log.add($0) }, [a, map])
        let reports = log.all
        let last = try #require(reports.last)
        #expect(last.totalBytes == 2_501_300)
        #expect(last.completedBytes == last.totalBytes)
        #expect(last.totalFiles == 3 && last.completedFiles == 3)
        #expect(last.fraction == 1)
        #expect(zip(reports, reports.dropFirst()).allSatisfy { $0.completedBytes <= $1.completedBytes })
        if !clone {
            let boundaries: Set<Int64> = [0, 1_000, 1_300, 2_501_000, 2_500_300, 2_501_300, 2_500_000, 300]
            #expect(reports.contains { !boundaries.contains($0.completedBytes) }, "a real copy reports bytes within a file")
        }
        bench.expectClean()
    }

    // MARK: Content

    @Test func copiesFileAndDirectoryWithContentModeAndExtendedAttributes() async throws {
        let bench = try Bench()
        let file = try bench.write("bron/a.txt", "inhoud")
        try bench.write("bron/map/b.txt", "diep")
        chmod(file.path, 0o640)
        chmod(bench.source.appending(path: "map/b.txt").path, 0o600)
        chmod(bench.source.appending(path: "map").path, 0o750)
        _ = setxattr(file.path, "nl.harmsen.test", "waarde", 6, 0, XATTR_NOFOLLOW)
        let summary = await bench.run(bench.engine(), [file, bench.source.appending(path: "map")])
        let copy = bench.destination.appending(path: "a.txt"), dir = bench.destination.appending(path: "map")
        #expect(summary.placed.map(\.path) == [copy.path, dir.path])
        #expect(text(copy) == "inhoud")
        #expect(info(copy).st_mode & 0o7777 == 0o640)
        var value = [CChar](repeating: 0, count: 16)
        #expect(getxattr(copy.path, "nl.harmsen.test", &value, 16, 0, XATTR_NOFOLLOW) == 6)
        #expect(text(dir.appending(path: "b.txt")) == "diep")
        #expect(info(dir.appending(path: "b.txt")).st_mode & 0o7777 == 0o600)
        #expect(info(dir).st_mode & 0o7777 == 0o750)
        #expect(text(file) == "inhoud")
        bench.expectClean()
    }

    @Test func symlinksAreCopiedAsSymlinks() async throws {
        let bench = try Bench()
        try bench.write("bron/a.txt")
        try FileManager.default.createSymbolicLink(atPath: bench.source.appending(path: "l").path, withDestinationPath: "a.txt")
        try bench.write("bron/map/x.txt")
        try FileManager.default.createSymbolicLink(atPath: bench.source.appending(path: "map/terug").path, withDestinationPath: "../a.txt")
        _ = await bench.run(bench.engine(), [bench.source.appending(path: "l"), bench.source.appending(path: "map")])
        let top = bench.destination.appending(path: "l"), inner = bench.destination.appending(path: "map/terug")
        #expect(info(top).st_mode & S_IFMT == S_IFLNK)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: top.path) == "a.txt")
        #expect(info(inner).st_mode & S_IFMT == S_IFLNK)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: inner.path) == "../a.txt")
        bench.expectClean()
    }

    @Test func movingASymlinkMovesTheLinkAndLeavesItsTarget() async throws {
        let bench = try Bench()
        let target = try bench.write("doel-van-link.txt", "doel")
        let link = bench.source.appending(path: "l")
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: target.path)
        _ = await bench.run(bench.engine(), [link], request: .move)
        #expect(!exists(link))
        #expect(info(bench.destination.appending(path: "l")).st_mode & S_IFMT == S_IFLNK)
        #expect(text(target) == "doel")
        bench.expectClean()
    }

    @Test func specialFilesAreSkippedAndReported() async throws {
        let bench = try Bench()
        try bench.write("bron/map/a.txt")
        mkfifo(bench.source.appending(path: "map/pijp").path, 0o644)
        mkfifo(bench.source.appending(path: "los").path, 0o644)
        let summary = await bench.run(bench.engine(), [bench.source.appending(path: "map"), bench.source.appending(path: "los")])
        #expect(names(bench.destination) == ["map"])
        #expect(names(bench.destination.appending(path: "map")) == ["a.txt"])
        #expect(overview(summary) == ["pijp: unsupported", "los: unsupported"])
        bench.expectClean()
    }

    @Test func hardLinksArriveAsTwoFiles() async throws {
        let bench = try Bench()
        let a = try bench.write("bron/map/a.txt", "gedeeld")
        link(a.path, bench.source.appending(path: "map/b.txt").path)
        _ = await bench.run(bench.engine(), [bench.source.appending(path: "map")])
        let copy = bench.destination.appending(path: "map")
        #expect(names(copy) == ["a.txt", "b.txt"])
        #expect(text(copy.appending(path: "b.txt")) == "gedeeld")
        #expect(info(copy.appending(path: "a.txt")).st_ino != info(copy.appending(path: "b.txt")).st_ino)
        bench.expectClean()
    }

    // MARK: Errors per item (AS15, AS27)

    @Test func vanishedSourceFailsAndTheRestGoesOn() async throws {
        let bench = try Bench()
        let gone = bench.source.appending(path: "weg.txt"), b = try bench.write("bron/b.txt")
        let summary = await bench.run(bench.engine(), [gone, b])
        #expect(names(bench.destination) == ["b.txt"])
        #expect(summary.problems == [.init(source: gone, reason: .failed(.notFound))])
        bench.expectClean()
    }

    @Test func unwritableDestinationFailsPerItemWithoutLeftovers() async throws {
        let bench = try Bench()
        let file = try bench.write("bron/a.txt")
        try bench.write("bron/map/b.txt")
        chmod(bench.destination.path, 0o555)
        defer { chmod(bench.destination.path, 0o755) }
        let summary = await bench.run(bench.engine(), [file, bench.source.appending(path: "map")])
        #expect(summary.problems.count == 2)
        #expect(summary.problems.allSatisfy { if case .failed(.permissionDenied) = $0.reason { true } else { false } })
        #expect(names(bench.destination).isEmpty)
        bench.expectClean()
    }

    // MARK: Duplicate (R38)

    @Test func duplicateUsesFinderCopyNames() async throws {
        let bench = try Bench()
        let file = try bench.write("bron/a.txt", "inhoud")
        try bench.write("bron/map/x.txt")
        let asker = Asker(.init(.stop))
        _ = await bench.run(bench.engine(), [file, bench.source.appending(path: "map")], into: bench.source, asker)
        _ = await bench.run(bench.engine(), [file], into: bench.source, asker)
        #expect(names(bench.source) == ["a copy 2.txt", "a copy.txt", "a.txt", "map", "map copy"])
        #expect(text(bench.source.appending(path: "a copy.txt")) == "inhoud")
        #expect(names(bench.source.appending(path: "map copy")) == ["x.txt"])
        #expect(asker.conflicts.isEmpty)
        bench.expectClean()
    }
}
