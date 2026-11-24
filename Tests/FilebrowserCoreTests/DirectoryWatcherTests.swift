import Foundation
import Synchronization
import Testing
@testable import FilebrowserCore

/// Collects watcher events with the moment they arrived.
final class EventRecorder: Sendable {
    private let log = Mutex<[(DirectoryWatcher.Event, ContinuousClock.Instant)]>([])

    func record(_ event: DirectoryWatcher.Event) { log.withLock { $0.append((event, .now)) } }
    var events: [DirectoryWatcher.Event] { log.withLock { $0.map(\.0) } }
    var times: [ContinuousClock.Instant] { log.withLock { $0.map(\.1) } }
}

/// Starts a watcher on `url`; the pauses keep fixture events from before the start out of the stream.
func startWatcher(
    _ url: URL, _ recorder: EventRecorder, interval: Duration = .seconds(0.5)
) async throws -> DirectoryWatcher {
    try await Task.sleep(for: .seconds(0.5))
    let watcher = DirectoryWatcher(url: url, interval: interval) { recorder.record($0) }
    watcher.start()
    try await Task.sleep(for: .seconds(0.3))
    return watcher
}

func pause(_ seconds: Double) async throws { try await Task.sleep(for: .seconds(seconds)) }

@Suite(.serialized) struct DirectoryWatcherTests {
    @Test func createFileGivesOneChangeWithinASecond() async throws {
        let tmp = try TempDir()
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        let created = ContinuousClock.now
        try tmp.file("nieuw.txt")
        try await pause(1.5)
        #expect(recorder.events == [.changed])
        #expect(try #require(recorder.times.first) - created < .seconds(1))
    }

    @Test(arguments: ["rename", "delete", "modify"])
    func existingFileOperationGivesChange(operation: String) async throws {
        let tmp = try TempDir()
        let file = try tmp.file("bestaand.txt", bytes: 10)
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        switch operation {
        case "rename": try FileManager.default.moveItem(at: file, to: tmp.url.appending(path: "ander.txt"))
        case "delete": try FileManager.default.removeItem(at: file)
        default: try Data(count: 99).write(to: file)
        }
        try await pause(1.0)
        #expect(recorder.events.first == .changed)
        #expect(!recorder.events.contains(.gone))
    }

    @Test func tenQuickFilesGiveAtMostTwoChanges() async throws {
        let tmp = try TempDir()
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        for i in 0..<10 { try tmp.file("f\(i).txt") }
        try await pause(1.5)
        #expect((1...2).contains(recorder.events.count))
    }

    @Test func burstOverTwoSecondsIsThrottledAndEndsWithTrailingChange() async throws {
        let tmp = try TempDir()
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        let begin = ContinuousClock.now
        for i in 0..<200 {
            try tmp.file("f\(i).txt")
            try await Task.sleep(until: begin + .seconds(0.01 * Double(i + 1)))
        }
        let lastFile = ContinuousClock.now
        try await pause(1.5)
        let times = recorder.times
        #expect((2...6).contains(times.count), "\(times.count) meldingen in \(lastFile - begin)")
        #expect(try #require(times.last) > lastFile)
        #expect(zip(times, times.dropFirst()).allSatisfy { $1 - $0 >= .seconds(0.45) })
        #expect(!recorder.events.contains(.gone))
    }

    @Test func createFileInDirectSubdirectoryGivesChange() async throws {
        let tmp = try TempDir()
        try tmp.dir("sub")
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        try tmp.file("sub/x.txt")
        try await pause(1.0)
        #expect(recorder.events == [.changed])
    }

    @Test func changeTwoLevelsDeeperIsIgnored() async throws {
        let tmp = try TempDir()
        let deep = try tmp.dir("a/b")
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        try Data(count: 5).write(to: deep.appending(path: "diep.txt"))
        try await pause(1.0)
        #expect(recorder.events.isEmpty)
    }

    @Test func removingWatchedDirectoryGivesGone() async throws {
        let tmp = try TempDir()
        try tmp.file("inhoud.txt")
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        defer { watcher.stop() }
        try FileManager.default.removeItem(at: tmp.url)
        try await pause(1.5)
        #expect(recorder.events.last == .gone)
        #expect(recorder.events.filter { $0 == .gone }.count == 1)
    }

    @Test func missingDirectoryGivesGoneOnStart() async throws {
        let recorder = EventRecorder()
        let watcher = try await startWatcher(URL(filePath: "/bestaat/niet/echt"), recorder)
        defer { watcher.stop() }
        try await pause(0.5)
        #expect(recorder.events == [.gone])
    }

    @Test func noEventsAfterStop() async throws {
        let tmp = try TempDir()
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder)
        watcher.stop()
        watcher.stop()
        try tmp.file("na-stop.txt")
        try await pause(1.0)
        #expect(recorder.events.isEmpty)
    }

    @Test func pendingTrailingChangeIsDroppedOnStop() async throws {
        let tmp = try TempDir()
        let recorder = EventRecorder()
        let watcher = try await startWatcher(tmp.url, recorder, interval: .seconds(3))
        try tmp.file("eerste.txt")
        try await pause(0.4)
        try tmp.file("tweede.txt")
        try await pause(0.6)
        watcher.stop()
        let countAtStop = recorder.events.count
        try await pause(3.0)
        #expect(countAtStop == 1)
        #expect(recorder.events.count == countAtStop)
    }
}
