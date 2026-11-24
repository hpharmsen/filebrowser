// Not checked against Finder (osascript duplicate hung on the automation prompt): all expectations below come from known Finder behaviour.
import Testing
@testable import FilebrowserCore

@Suite struct CopyNamingTests {
    /// A taken-check over a fixed set of names.
    private func taken(_ names: String...) -> (String) -> Bool { { names.contains($0) } }

    @Test(arguments: [
        ("a.txt", ["a.txt"], "a copy.txt"),
        ("a.txt", ["a.txt", "a copy.txt"], "a copy 2.txt"),
        ("a.txt", ["a.txt", "a copy.txt", "a copy 2.txt"], "a copy 3.txt"),
        ("proj", ["proj"], "proj copy"),
        ("proj", ["proj", "proj copy"], "proj copy 2"),
        ("archive.tar.gz", ["archive.tar.gz"], "archive.tar copy.gz"),
        ("Makefile", ["Makefile"], "Makefile copy"),
        ("b copy.txt", ["b copy.txt"], "b copy 2.txt"),
        ("c copy", ["c copy"], "c copy 2"),
        ("a copy 2.txt", ["a.txt", "a copy.txt", "a copy 2.txt"], "a copy 3.txt"),
        (".zshrc", [".zshrc"], ".zshrc copy"),
        ("Tool.app", ["Tool.app"], "Tool copy.app"),
    ])
    func duplicate(name: String, existing: [String], expected: String) {
        #expect(CopyNaming.duplicate(name) { existing.contains($0) } == expected)
    }

    @Test(arguments: [
        ("a.txt", ["a.txt"], "a 2.txt"),
        ("a.txt", ["a.txt", "a 2.txt"], "a 3.txt"),
        ("proj", ["proj"], "proj 2"),
        ("archive.tar.gz", ["archive.tar.gz"], "archive.tar 2.gz"),
        ("a.txt", [], "a.txt"),
    ])
    func keepBoth(name: String, existing: [String], expected: String) {
        #expect(CopyNaming.keepBoth(name) { existing.contains($0) } == expected)
    }

    @Test func archiveOfOneItem() {
        #expect(CopyNaming.archive(["a.txt"], isTaken: taken()) == "a.txt.zip")
        #expect(CopyNaming.archive(["proj"], isTaken: taken()) == "proj.zip")
        #expect(CopyNaming.archive(["a.txt"], isTaken: taken("a.txt.zip")) == "a.txt 2.zip")
        #expect(CopyNaming.archive(["a.txt"], isTaken: taken("a.txt.zip", "a.txt 2.zip")) == "a.txt 3.zip")
    }

    @Test func archiveOfSeveralItems() {
        #expect(CopyNaming.archive(["a.txt", "b.txt"], isTaken: taken()) == "Archive.zip")
        #expect(CopyNaming.archive(["a.txt", "b.txt"], isTaken: taken("Archive.zip")) == "Archive 2.zip")
    }
}
