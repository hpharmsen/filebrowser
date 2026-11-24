import Darwin
import Foundation
import Synchronization
import Testing
@testable import FilebrowserCore

/// Collects progress reports from any thread.
private final class Recorder: Sendable {
    let values = Mutex<[DirectorySize]>([])
    func record(_ size: DirectorySize) { values.withLock { $0.append(size) } }
    var all: [DirectorySize] { values.withLock { $0 } }
}

@Suite struct DirectorySizerTests {
    @Test func sumOfEverythingBelow() async throws {
        let tmp = try TempDir()
        try tmp.file("a", bytes: 100)
        try tmp.file("b", bytes: 200)
        try tmp.file("c", bytes: 300)
        try tmp.dir("sub")
        try tmp.file("sub/d", bytes: 400)
        let size = try await DirectorySizer.size(of: tmp.url)
        #expect(size == DirectorySize(bytes: 1000, files: 4, skipped: false))
    }

    @Test func symlinksAreNotFollowed() async throws {
        let tmp = try TempDir(), big = try TempDir()
        try big.file("groot", bytes: 100_000)
        try tmp.file("a", bytes: 10)
        try tmp.link("naar-groot", to: big.url.path)
        try tmp.link("naar-file", to: big.url.appending(path: "groot").path)
        let size = try await DirectorySizer.size(of: tmp.url)
        #expect(size.bytes == 10)
        #expect(size.files == 1)
    }

    @Test func emptyDirectoryIsZero() async throws {
        let tmp = try TempDir()
        #expect(try await DirectorySizer.size(of: tmp.url) == DirectorySize())
    }

    @Test func reportsProgressForManyFiles() async throws {
        let tmp = try TempDir()
        for i in 0..<2_500 { try tmp.file("f\(i)", bytes: 1) }
        let recorder = Recorder()
        let size = try await DirectorySizer.size(of: tmp.url) { recorder.record($0) }
        #expect(size.files == 2_500)
        #expect(size.bytes == 2_500)
        let reports = recorder.all
        #expect(reports.count >= 2)
        #expect(reports.allSatisfy { $0.files < 2_500 && $0.bytes == Int64($0.files) })
        #expect(reports.map(\.files) == reports.map(\.files).sorted())
    }

    @Test func cancellingStopsWithoutFinalValue() async throws {
        let tmp = try TempDir()
        for i in 0..<2_500 { try tmp.file("f\(i)", bytes: 1) }
        let recorder = Recorder()
        let task = Task {
            try await DirectorySizer.size(of: tmp.url) { size in
                recorder.record(size)
                withUnsafeCurrentTask { $0?.cancel() }  // cancel from inside, at the first report
            }
        }
        let result = await task.result
        #expect(throws: CancellationError.self) { try result.get() }
        #expect(recorder.all.count == 1)
    }

    @Test func unreadableSubdirectoryIsSkippedAndReported() async throws {
        let tmp = try TempDir()
        try tmp.file("a", bytes: 50)
        let locked = try tmp.dir("dicht")
        try tmp.file("dicht/b", bytes: 500)
        chmod(locked.path, 0)
        defer { chmod(locked.path, 0o755) }
        let size = try await DirectorySizer.size(of: tmp.url)
        #expect(size.bytes == 50)
        #expect(size.skipped)
    }
}
