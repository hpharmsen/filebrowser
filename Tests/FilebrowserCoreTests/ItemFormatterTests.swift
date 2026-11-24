import Foundation
import Testing
@testable import FilebrowserCore

@Suite struct ItemFormatterTests {
    let amsterdam = TimeZone(identifier: "Europe/Amsterdam")!

    /// A date built from wall-clock components in the given time zone.
    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    @Test func dateAndSizeOfExampleFile() throws { // AE9
        let tmp = try TempDir()
        let url = try tmp.file("rapport.pdf", bytes: 1_234_567)
        try tmp.touch(url, date(2026, 3, 3, 9, 5, in: amsterdam))
        let item = try FileItem(url: url)
        let formatter = ItemFormatter(timeZone: amsterdam)
        #expect(formatter.date(item) == "03-03-2026 09:05")
        #expect(formatter.size(item) == "1.206")
        #expect(formatter.name(item) == "rapport.pdf")
    }

    @Test func dateUsesInjectedTimeZone() throws {
        let tmp = try TempDir()
        let url = try tmp.file("a.txt")
        try tmp.touch(url, date(2026, 3, 3, 9, 5, in: amsterdam))
        #expect(ItemFormatter(timeZone: .gmt).date(try FileItem(url: url)) == "03-03-2026 08:05")
    }

    @Test(arguments: [(2027, 1, 1, 0, 0, "01-01-2027 00:00"), (2026, 12, 31, 23, 59, "31-12-2026 23:59")])
    func datePadsAndUses24Hours(y: Int, m: Int, d: Int, h: Int, min: Int, expected: String) throws {
        let tmp = try TempDir()
        let url = try tmp.file("a.txt")
        try tmp.touch(url, date(y, m, d, h, min, in: amsterdam))
        #expect(ItemFormatter(timeZone: amsterdam).date(try FileItem(url: url)) == expected)
    }

    @Test(arguments: [(0, "0"), (1, "1"), (1024, "1"), (1025, "2"), (1_048_576, "1.024")])
    func sizeRoundsUpToKB(bytes: Int, expected: String) throws {
        let tmp = try TempDir()
        #expect(ItemFormatter().size(try FileItem(url: tmp.file("f", bytes: bytes))) == expected)
    }

    @Test func largeSizeGetsTwoSeparators() throws {
        let tmp = try TempDir()
        let url = try tmp.file("groot")
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: 1 << 30) // sparse, 1 GiB logical
        try handle.close()
        #expect(ItemFormatter().size(try FileItem(url: url)) == "1.048.576")
    }

    @Test func suffixesAndEmptySizes() throws {
        let tmp = try TempDir()
        let formatter = ItemFormatter()
        let map = try FileItem(url: tmp.dir("map"))
        let file = try FileItem(url: tmp.file("a.txt", bytes: 3000))
        let linkToFile = try FileItem(url: tmp.link("naar-file", to: "a.txt"))
        let linkToDir = try FileItem(url: tmp.link("naar-map", to: "map"))
        let broken = try FileItem(url: tmp.link("kapot", to: "/bestaat/niet"))
        let app = try FileItem(url: tmp.dir("Tool.app"))
        #expect([map, file, linkToFile, linkToDir, broken, app].map(formatter.name)
            == ["map/", "a.txt", "naar-file@", "naar-map@", "kapot@", "Tool.app"])
        #expect(formatter.size(map) == "")
        #expect(formatter.size(linkToDir) == "")
        #expect(formatter.size(app) == "")
        #expect(formatter.size(file) == "3")
    }
}
