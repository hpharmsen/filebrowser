import Foundation
import Testing
@testable import FilebrowserCore

extension TempDir {
    /// Sets the modification date of an item.
    func touch(_ item: URL, _ date: Date) throws {
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: item.path)
    }

    /// All items in this directory, in random order.
    func items() throws -> [FileItem] {
        try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            .map(FileItem.init(url:)).shuffled()
    }
}

/// Names of sorted items, canonically composed for comparison.
func names(_ items: [FileItem]) -> [String] { items.map(\.name.precomposedStringWithCanonicalMapping) }

@Suite struct ItemSorterTests {
    @Test func defaultOrderDirectoriesFirstCaseInsensitiveNumeric() throws {
        let tmp = try TempDir()
        try ["alpha", "Beta"].forEach { try tmp.dir($0) }
        try ["file10.txt", "B.txt", "file2.txt", "a.txt"].forEach { try tmp.file($0) }
        #expect(names(ItemSorter.sorted(try tmp.items())) == ["alpha", "Beta", "a.txt", "B.txt", "file2.txt", "file10.txt"])
    }

    @Test func nameDescendingKeepsDirectoriesOnTop() throws {
        let tmp = try TempDir()
        try ["a", "b"].forEach { try tmp.dir($0) }
        try ["x.txt", "y.txt"].forEach { try tmp.file($0) }
        let sorted = ItemSorter.sorted(try tmp.items(), by: ItemSortOrder(column: .name, ascending: false))
        #expect(names(sorted) == ["b", "a", "y.txt", "x.txt"])
    }

    @Test func dateBothDirectionsKeepsDirectoriesOnTop() throws {
        let tmp = try TempDir()
        let old = Date(timeIntervalSince1970: 1_000_000_000), new = Date(timeIntervalSince1970: 1_700_000_000)
        try tmp.touch(tmp.dir("oudeMap"), old)
        try tmp.touch(tmp.dir("nieuweMap"), new)
        try tmp.touch(tmp.file("oud.txt"), old)
        try tmp.touch(tmp.file("nieuw.txt"), new)
        let items = try tmp.items()
        #expect(names(ItemSorter.sorted(items, by: ItemSortOrder(column: .modified, ascending: false)))
            == ["nieuweMap", "oudeMap", "nieuw.txt", "oud.txt"])
        #expect(names(ItemSorter.sorted(items, by: ItemSortOrder(column: .modified, ascending: true)))
            == ["oudeMap", "nieuweMap", "oud.txt", "nieuw.txt"])
    }

    @Test func sizeBothDirectionsKeepsDirectoriesOnTop() throws {
        let tmp = try TempDir()
        try ["a", "b"].forEach { try tmp.dir($0) }
        try tmp.file("klein.txt", bytes: 10)
        try tmp.file("groot.txt", bytes: 5000)
        let items = try tmp.items()
        #expect(names(ItemSorter.sorted(items, by: ItemSortOrder(column: .size))) == ["a", "b", "klein.txt", "groot.txt"])
        #expect(names(ItemSorter.sorted(items, by: ItemSortOrder(column: .size, ascending: false)))
            == ["a", "b", "groot.txt", "klein.txt"])
    }

    @Test func equalValuesFallBackToName() throws {
        let tmp = try TempDir()
        let date = Date(timeIntervalSince1970: 1_500_000_000)
        try ["c.txt", "A.txt", "b.txt"].forEach { try tmp.touch(tmp.file($0, bytes: 7), date) }
        for column in ItemSortOrder.Column.allCases where column != .name {
            #expect(names(ItemSorter.sorted(try tmp.items(), by: ItemSortOrder(column: column))) == ["A.txt", "b.txt", "c.txt"])
        }
    }

    @Test func symlinkToDirectorySortsWithDirectoriesAndPackageWithFiles() throws {
        let tmp = try TempDir()
        try tmp.dir("zmap")
        try tmp.dir("Atool.app")
        try tmp.file("b.txt")
        try tmp.link("link", to: "zmap")
        #expect(names(ItemSorter.sorted(try tmp.items())) == ["link", "zmap", "Atool.app", "b.txt"])
    }

    @Test func nfdNameSortsWithoutCrash() throws {
        let tmp = try TempDir()
        try ["zebra.txt", "e\u{0301}clair.txt", "dag.txt"].forEach { try tmp.file($0) }
        #expect(names(ItemSorter.sorted(try tmp.items())) == ["dag.txt", "\u{e9}clair.txt", "zebra.txt"])
    }

    @Test func emptyInputGivesEmptyOutput() {
        #expect(ItemSorter.sorted([]).isEmpty)
    }

    @Test func clickingSameColumnReversesOtherColumnStartsAscending() {
        let byName = ItemSortOrder()
        #expect(byName.toggled(.name) == ItemSortOrder(column: .name, ascending: false))
        #expect(byName.toggled(.name).toggled(.name) == byName)
        #expect(byName.toggled(.name).toggled(.size) == ItemSortOrder(column: .size, ascending: true))
    }

    @Test func sortOrderRoundTripsThroughJSON() throws {
        let order = ItemSortOrder(column: .modified, ascending: false)
        let decoded = try JSONDecoder().decode(ItemSortOrder.self, from: JSONEncoder().encode(order))
        #expect(decoded == order)
    }
}
