import Darwin
import Foundation
import Testing
@testable import FilebrowserCore

let isDebugBuild: Bool = {
    #if DEBUG
    true
    #else
    false
    #endif
}()

/// Resident memory of this process in bytes (rough).
func residentBytes() -> Int {
    var info = mach_task_basic_info()
    var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
    let result = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
        }
    }
    return result == KERN_SUCCESS ? Int(info.resident_size) : 0
}

@Suite struct DirectoryListerTests {
    @Test func listsSortedItemsWithKinds() async throws {
        let tmp = try TempDir()
        try tmp.dir("map")
        try tmp.dir("Tool.app")
        try tmp.file("a.txt")
        try tmp.file(".verborgen")
        try tmp.link("naar-map", to: "map")
        try tmp.link("naar-file", to: "a.txt")
        try tmp.link("kapot", to: "/bestaat/niet")
        let items = try await DirectoryLister.list(tmp.url)
        #expect(names(items) == ["map", "naar-map", ".verborgen", "a.txt", "kapot", "naar-file", "Tool.app"])
        #expect(items.map(\.kind) == [.directory, .symlinkToDirectory, .file, .file, .brokenSymlink, .symlinkToFile, .package])
    }

    @Test func honoursGivenSortOrder() async throws {
        let tmp = try TempDir()
        try tmp.dir("map")
        try tmp.file("klein", bytes: 1)
        try tmp.file("groot", bytes: 9000)
        let items = try await DirectoryLister.list(tmp.url, order: ItemSortOrder(column: .size, ascending: false))
        #expect(names(items) == ["map", "groot", "klein"])
    }

    @Test func emptyDirectoryGivesEmptyList() async throws {
        let tmp = try TempDir()
        #expect(try await DirectoryLister.list(tmp.url).isEmpty)
    }

    @Test func nfdNameIsListed() async throws {
        let tmp = try TempDir()
        try tmp.file("e\u{0301}clair.txt")
        try tmp.file("dag.txt")
        #expect(names(try await DirectoryLister.list(tmp.url)) == ["dag.txt", "\u{e9}clair.txt"])
    }

    @Test func missingPathIsNotFound() async {
        await #expect(throws: ListingError.notFound) {
            try await DirectoryLister.list(URL(filePath: "/bestaat/niet/echt"))
        }
    }

    @Test func fileIsNotADirectory() async throws {
        let tmp = try TempDir()
        let file = try tmp.file("a.txt")
        await #expect(throws: ListingError.notADirectory) { try await DirectoryLister.list(file) }
    }

    @Test func unreadableDirectoryIsNoPermission() async throws {
        let tmp = try TempDir()
        let locked = try tmp.dir("dicht")
        try tmp.file("dicht/geheim.txt")
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path) }
        await #expect(throws: ListingError.noPermission) { try await DirectoryLister.list(locked) }
    }

    @Test func cancelledListingThrowsCancelled() async throws {
        let tmp = try TempDir()
        for i in 0..<3000 { try tmp.file("f\(i)") }
        let task = Task { try await DirectoryLister.list(tmp.url) }
        task.cancel()
        let result = await task.result
        #expect(throws: ListingError.cancelled) { try result.get() }
    }

    @Test(.enabled(if: !isDebugBuild), arguments: [(10_000, 0.25), (100_000, 2.5)])
    func benchmarkStaysWithinBudget(count: Int, budget: Double) async throws { // KTD21
        let tmp = try TempDir()
        for i in 0..<count { FileManager.default.createFile(atPath: tmp.url.appending(path: "f\(i)").path, contents: nil) }
        let before = residentBytes()
        let start = ContinuousClock.now
        let items = try await DirectoryLister.list(tmp.url)
        let elapsed = ContinuousClock.now - start
        let grownMB = Double(residentBytes() - before) / 1_048_576
        print("BENCH \(count) items: \(elapsed), resident +\(String(format: "%.1f", grownMB)) MB")
        #expect(items.count == count)
        #expect(elapsed < .seconds(budget))
        if count == 100_000 { #expect(grownMB <= 60) }
    }
}
