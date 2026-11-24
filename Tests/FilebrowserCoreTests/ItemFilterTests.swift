import Foundation
import Testing
@testable import FilebrowserCore

/// Items without disk I/O; the filter only looks at the name.
private func items(_ names: [String]) -> [FileItem] {
    names.map { FileItem(url: URL(filePath: "/x/\($0)"), values: URLResourceValues()) }
}

/// Names of the visible items for a filter.
private func visible(_ names: [String], _ filter: String) -> [String] {
    let list = items(names)
    return ItemFilter.visibleIndices(in: list, filter: filter).map { list[$0].name }
}

@Suite struct ItemFilterTests {
    let home = ["Pictures", "proj", "Public", "Desktop", "Applications"]
    let dotted = [".zshrc", "notes.txt", ".claude", "zsh-tips.md"]

    @Test func prefixMatchKeepsOrder() {
        #expect(visible(home, "p") == ["Pictures", "proj", "Public"])
        #expect(visible(home, "pr") == ["proj"])
    }

    @Test func fallsBackToSubstringWhenNoPrefixMatches() {
        let names = ["2026-11-24-filebrowser-requirements.md", "2026-11-20-notes.md"]
        #expect(visible(names, "req") == ["2026-11-24-filebrowser-requirements.md"])
    }

    @Test func hiddenOnlyWithLeadingDot() {
        #expect(visible(dotted, "") == ["notes.txt", "zsh-tips.md"])
        #expect(visible(dotted, ".") == [".zshrc", ".claude"])
        #expect(visible(dotted, ".z") == [".zshrc"])
    }

    @Test func caseInsensitive() {
        #expect(visible(home, "P") == visible(home, "p"))
    }

    @Test func substringDoesNotRevealHidden() {
        #expect(visible([".zshrc", "notes.txt"], "zsh") == [])
    }

    @Test func plainLetterMatchesNFDAccent() {
        #expect(visible(["E\u{0301}clair.txt", "zon"], "e") == ["E\u{0301}clair.txt"])
    }

    @Test func accentedFilterMatchesPlainName() {
        #expect(visible(["eclair.txt", "zon"], "é") == ["eclair.txt"])
    }

    @Test func filterWithSpace() {
        #expect(visible(["mijn document.txt", "mijnmap"], "mijn d") == ["mijn document.txt"])
    }

    @Test func noMatchGivesEmptyList() {
        #expect(visible(home, "xyz") == [])
    }

    @Test func emptyItemsGiveEmptyList() {
        #expect(visible([], "") == [])
        #expect(visible([], "a") == [])
    }

    @Test func prefixMatchesDropSubstringMatches() {
        #expect(visible(["data.csv", "metadata.json", "Database"], "data") == ["data.csv", "Database"])
    }

    @Test func emptyFilterShowsAllVisibleInOrder() {
        #expect(visible(home, "") == home)
    }

    #if !DEBUG
    /// Fastest of several warm runs, in milliseconds.
    private func fastest(_ list: [FileItem], _ filter: String) -> Double {
        let clock = ContinuousClock()
        let best = (0..<10).map { _ in clock.measure { _ = ItemFilter.visibleIndices(in: list, filter: filter) } }.min()!
        return Double(best.components.attoseconds) / 1e15 + Double(best.components.seconds) * 1000
    }

    @Test(arguments: [(10_000, 2.0), (100_000, 10.0)])
    func benchmark(count: Int, budget: Double) {
        let list = items((0..<count).map { "Bestand-\($0) verslag.txt" })
        for filter in ["bestand-12", "verslag", "zzz", ""] {
            let ms = fastest(list, filter)
            print("ItemFilter \(count) items, filter '\(filter)': \(ms) ms")
            #expect(ms < budget, "\(count) items, filter '\(filter)': \(ms) ms")
        }
    }
    #endif
}
