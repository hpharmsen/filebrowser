import Foundation
import Testing
@testable import FilebrowserCore

private typealias Effect = BrowserState.Effect

private func dir(_ path: String) -> URL { URL(filePath: path, directoryHint: .isDirectory) }

/// Items under `parent`: a name ending in "/" is a directory, ".app" a package, anything else a file.
private func items(_ names: [String], in parent: String, modified: [Date] = []) throws -> [FileItem] {
    let tmp = try TempDir()
    let keys = Set(FileItem.resourceKeys)
    let dirValues = try tmp.dir("d").resourceValues(forKeys: keys)
    let packageValues = try tmp.dir("p.app").resourceValues(forKeys: keys)
    return names.enumerated().map { i, name in
        var values = name.hasSuffix("/") ? dirValues : name.hasSuffix(".app") ? packageValues : URLResourceValues()
        if i < modified.count { values.contentModificationDate = modified[i] }
        return FileItem(url: dir(parent).appending(path: name), values: values)
    }
}

/// One window: drives BrowserState with a test clock and remembers the last listing request.
private struct Window {
    var state = BrowserState()
    var effects: [Effect] = []
    var now = ContinuousClock.now
    var sequence = 0

    /// A window that has finished navigating to `path`.
    init(_ path: String, _ names: [String]) throws {
        navigate(path)
        try arrive(names, in: path)
    }

    init(_ path: String, items: [FileItem]) {
        navigate(path)
        arrive(items)
    }

    mutating func send(_ inputs: BrowserState.Input...) {
        effects = inputs.flatMap { state.handle($0, at: now) }
        for case let .list(_, seq) in effects { sequence = seq }
    }

    mutating func navigate(_ path: String) { send(.navigate(dir(path))) }
    mutating func type(_ text: String) { effects = text.flatMap { state.handle(.key(.text(String($0))), at: now) }; track() }
    mutating func key(_ key: BrowserState.Key, repeated: Bool = false) { send(.key(key, repeated: repeated)) }
    mutating func command(_ command: BrowserState.Command) { send(.command(command)) }
    mutating func arrive(_ items: [FileItem], order: ItemSortOrder = ItemSortOrder()) {
        send(.itemsArrived(items, order: order, sequence: sequence))
    }
    mutating func arrive(_ names: [String], in path: String) throws { arrive(try items(names, in: path)) }
    mutating func select(_ names: String...) { send(.userSelected(names.map(url))) }

    private mutating func track() { for case let .list(_, seq) in effects { sequence = seq } }

    var listed: String? { effects.compactMap { if case let .list(url, _) = $0 { url.path } else { nil } }.last }
    var visible: [String] { state.visibleRows.map { state.items[$0].name } }
    var selected: [String] { state.selection.map(\.lastPathComponent) }
    var directory: String? { state.directory?.path }
    var hasMessage: Bool { effects.contains { if case .message = $0 { true } else { false } } }
    func url(_ name: String) -> URL { state.items.first { $0.name == name }?.url ?? URL(filePath: "/missing/\(name)") }
}

@Suite struct BrowserStateTests {
    let home = ["Desktop/", "Pictures/", "proj/", "Public/", "plan.md", "notes.txt"]

    // MARK: Letters

    @Test func lettersFilterFocusAppendToFilter() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        #expect(w.state.filter == "p")
        #expect(w.visible == ["Pictures", "proj", "Public", "plan.md"])
        w.type("r")
        #expect(w.visible == ["proj"])
        #expect(w.state.focus == .filter)
    }

    @Test func lettersListFocusTypeSelectAE6() throws {
        var w = try Window("/x", ["alpha.txt", "beta.txt"])
        w.key(.down)
        w.type("b")
        #expect(w.selected == ["beta.txt"])
        #expect(w.state.filter == "")
        #expect(w.visible == ["alpha.txt", "beta.txt"])
    }

    @Test func typeSelectBufferWithinOneSecond() throws {
        var w = try Window("/x", ["alpha.txt", "bar.txt", "beta.txt"])
        w.key(.down)
        w.type("b")
        #expect(w.selected == ["bar.txt"])
        w.now += .milliseconds(500)
        w.type("e")
        #expect(w.selected == ["beta.txt"])
    }

    @Test func typeSelectBufferEmptiesAfterPause() throws {
        var w = try Window("/x", ["alpha.txt", "bar.txt", "beta.txt"])
        w.key(.down)
        w.type("b")
        w.now += .milliseconds(1500)
        w.type("a")
        #expect(w.selected == ["alpha.txt"])
    }

    @Test func typeSelectOnlySearchesVisibleRows() throws {
        var w = try Window("/x", ["alpha.txt", "beta.txt", ".bashrc"])
        w.key(.down)
        w.type("b")
        #expect(w.selected == ["beta.txt"])
    }

    @Test func typeSelectWithoutMatchKeepsSelection() throws {
        var w = try Window("/x", ["alpha.txt", "beta.txt"])
        w.key(.down)
        w.type("z")
        #expect(w.selected == ["alpha.txt"])
    }

    // MARK: Dot as first character

    @Test func dotFirstFilterFocusShowsHiddenItems() throws {
        var w = try Window("/Users/hp", [".config/", ".ssh/", "proj/", ".zshrc", "notes.txt"])
        #expect(w.visible == ["proj", "notes.txt"])
        w.type(".")
        #expect(w.visible == [".config", ".ssh", ".zshrc"])
    }

    @Test func dotFilterSlashOpensFirstHiddenDirectory() throws {
        var w = try Window("/Users/hp", [".config/", ".ssh/", "proj/", ".zshrc"])
        w.type("./")
        #expect(w.listed == "/Users/hp/.config")
    }

    @Test func dotListFocusTypeSelects() throws {
        var w = try Window("/x", ["alpha.txt", "beta.txt"])
        w.key(.down)
        w.type(".")
        #expect(w.state.filter == "")
        #expect(w.selected == ["alpha.txt"])
    }

    // MARK: Slash

    @Test func slashFilterFocusF1TypesIntoProj() throws {
        var w = try Window("/Users/hp", home)
        w.type("pr/")
        #expect(w.listed == "/Users/hp/proj")
        #expect(w.state.filter == "")
    }

    @Test func slashFilterFocusOpensFirstDirectoryAE5() throws {
        var w = try Window("/Users/hp", home)
        w.type("p/")
        #expect(w.listed == "/Users/hp/Pictures")
    }

    @Test func slashFilterFocusWithoutDirectoryDoesNothingAE5() throws {
        var w = try Window("/Users/hp", home)
        w.type("pl")
        #expect(w.visible == ["plan.md"])
        w.type("/")
        #expect(w.effects.isEmpty)
        #expect(w.state.filter == "pl")
        #expect(w.directory == "/Users/hp")
    }

    @Test func slashFilterFocusSkipsPackageAE11() throws {
        var w = try Window("/Applications", ["Utilities/", "Safari.app", "Slack.app"])
        w.type("saf")
        w.key(.enter)
        #expect(w.effects == [.open([w.url("Safari.app")])])
        w.type("/")
        #expect(w.effects.isEmpty)
    }

    @Test func slashFilterFocusSkipsPackageForLaterDirectory() throws {
        var w = try Window("/x", ["Sites/", "Safari.app"])
        w.type("sa")
        #expect(w.visible == ["Safari.app"])
        w.type("/")
        #expect(w.effects.isEmpty)
    }

    @Test func slashListFocusOpensSingleSelectedDirectory() throws {
        var w = try Window("/x", ["src/", "tests/", "a.txt"])
        w.select("tests")
        w.type("/")
        #expect(w.listed == "/x/tests")
    }

    @Test func slashListFocusOnFileOrPackageDoesNothing() throws {
        var w = try Window("/x", ["src/", "Tool.app", "a.txt"])
        w.select("a.txt")
        w.type("/")
        #expect(w.effects.isEmpty)
        w.select("Tool.app")
        w.type("/")
        #expect(w.effects.isEmpty)
    }

    @Test func slashListFocusMultipleSelectionDoesNothingAS26() throws {
        var w = try Window("/x", ["src/", "a.txt", "b.txt"])
        w.select("a.txt", "b.txt", "src")
        w.type("/")
        #expect(w.effects.isEmpty)
    }

    @Test func repeatedSlashDoesNotNavigate() throws {
        var w = try Window("/Users/hp", home)
        w.type("pr")
        w.key(.text("/"), repeated: true)
        #expect(w.effects.isEmpty)
    }

    // MARK: Space

    @Test func spaceFilterFocusAppendsToFilterAE13() throws {
        var w = try Window("/x", ["mijn foto.jpg", "mijnenveger"])
        w.type("mijn ")
        #expect(w.state.filter == "mijn ")
        #expect(w.effects.allSatisfy { if case .quickLook = $0 { false } else { true } })
    }

    @Test func spaceListFocusOpensQuickLookAE13() throws {
        var w = try Window("/x", ["foto.jpg", "zee.jpg"])
        w.key(.down)
        w.type(" ")
        #expect(w.effects == [.quickLook([w.url("foto.jpg")])])
        #expect(w.state.filter == "")
    }

    // MARK: Enter

    @Test func enterFilterFocusOpensTopItem() throws {
        var w = try Window("/Users/hp", home)
        w.type("pla")
        w.key(.enter)
        #expect(w.effects == [.open([w.url("plan.md")])])
    }

    @Test func enterFilterFocusWithEmptyFilterOpensTopItemAS2() throws {
        var w = try Window("/Users/hp", home)
        w.key(.enter)
        #expect(w.listed == "/Users/hp/Desktop")
    }

    @Test func enterFilterFocusOnEmptyListDoesNothing() throws {
        var w = try Window("/Users/hp", home)
        w.type("zzz")
        w.key(.enter)
        #expect(w.effects.isEmpty)
    }

    @Test func enterListFocusOpensSelection() throws {
        var w = try Window("/x", ["src/", "a.txt", "b.txt"])
        w.select("b.txt")
        w.key(.enter)
        #expect(w.effects == [.open([w.url("b.txt")])])
        w.select("src")
        w.key(.enter)
        #expect(w.listed == "/x/src")
    }

    @Test func enterListFocusMultipleOpensOnlyFilesAS26() throws {
        var w = try Window("/x", ["src/", "a.txt", "b.txt"])
        w.select("a.txt", "b.txt", "src")
        w.key(.enter)
        #expect(w.effects == [.open([w.url("a.txt"), w.url("b.txt")])])
    }

    @Test func enterOnBrokenSymlinkGivesMessage() throws {
        let tmp = try TempDir()
        try tmp.link("kapot", to: "/bestaat/niet")
        var w = Window(tmp.url.path, items: [try FileItem(url: tmp.url.appending(path: "kapot"))])
        w.type("kap")
        w.key(.enter)
        #expect(w.hasMessage)
        #expect(w.listed == nil)
    }

    @Test func enterOnDirectorySymlinkKeepsLogicalPathAS8() throws {
        let tmp = try TempDir()
        try tmp.dir("map")
        try tmp.link("naar-map", to: "map")
        let path = tmp.url.path
        var w = Window(path, items: [try FileItem(url: tmp.url.appending(path: "naar-map"))])
        w.key(.enter)
        #expect(w.listed == path + "/naar-map")
        w.arrive([])
        #expect(w.directory == path + "/naar-map")
        w.key(.backspace)
        #expect(w.listed == path)
    }

    @Test func repeatedEnterDoesNothing() throws {
        var w = try Window("/Users/hp", home)
        w.key(.enter, repeated: true)
        #expect(w.effects.isEmpty)
    }

    // MARK: Backspace

    @Test func backspaceFilterFocusRemovesCharThenGoesUpAE4() throws {
        var w = try Window("/Users/hp", home)
        w.type("pr")
        w.key(.backspace)
        #expect(w.state.filter == "p")
        w.key(.backspace)
        #expect(w.state.filter == "")
        #expect(w.effects.isEmpty)
        w.key(.backspace)
        #expect(w.listed == "/Users")
    }

    @Test func backspaceListFocusSameAsFilterFocusAS3() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("proj")
        w.key(.backspace)
        #expect(w.state.filter == "")
        w.key(.backspace)
        #expect(w.listed == "/Users")
    }

    @Test func backspaceAtRootDoesNothing() throws {
        var w = try Window("/", ["Users/", "Applications/"])
        w.key(.backspace)
        #expect(w.effects.isEmpty)
        #expect(w.directory == "/")
    }

    @Test func heldBackspaceStopsAtEmptyFilterAS28() throws {
        var w = try Window("/Users/hp", home)
        w.type("pr")
        w.key(.backspace)
        for _ in 0..<10 { w.key(.backspace, repeated: true) }
        #expect(w.state.filter == "")
        #expect(w.directory == "/Users/hp")
        #expect(w.state.focus == .filter)
        w.key(.backspace)
        #expect(w.listed == "/Users")
    }

    @Test func backspaceToParentScrollsToOriginWithoutSelectingAS7() throws {
        var w = try Window("/Users/hp", home)
        w.key(.backspace)
        try w.arrive(["hp/", "shared/"], in: "/Users")
        #expect(w.effects == [.scrollTo(w.url("hp"))])
        #expect(w.state.selection.isEmpty)
        #expect(w.state.focus == .filter)
    }

    @Test func navigateToFurtherAncestorScrollsToOriginWithoutSelectingAS7() throws {
        var w = try Window("/Users/hp/proj/src", ["main.swift"])
        w.navigate("/Users")
        try w.arrive(["hp/", "shared/"], in: "/Users")
        #expect(w.effects == [.scrollTo(w.url("hp"))])
        #expect(w.state.selection.isEmpty)
        #expect(w.state.focus == .filter)
    }

    // MARK: Escape

    @Test func escapeFilterFocusClearsFilter() throws {
        var w = try Window("/Users/hp", home)
        w.type("pr")
        w.key(.escape)
        #expect(w.state.filter == "")
        #expect(w.visible.count == home.count)
        #expect(w.state.focus == .filter)
    }

    @Test func escapeListFocusClearsFilterAndFocusesFilterAS3() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.key(.down)
        w.key(.escape)
        #expect(w.state.filter == "")
        #expect(w.state.focus == .filter)
        #expect(w.state.selection.isEmpty)
    }

    // MARK: Arrow down and up

    @Test func arrowDownFilterFocusSelectsRow1() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.key(.down)
        #expect(w.state.focus == .list)
        #expect(w.selected == ["Pictures"])
        #expect(w.state.filter == "p")
    }

    @Test func arrowDownFilterFocusOnEmptyListDoesNothing() throws {
        var w = try Window("/Users/hp", home)
        w.type("zzz")
        w.key(.down)
        #expect(w.state.focus == .filter)
        #expect(w.state.selection.isEmpty)
    }

    @Test func arrowDownListFocusMovesSelectionAndStopsAtEnd() throws {
        var w = try Window("/x", ["a", "b", "c"])
        w.key(.down)
        w.key(.down)
        #expect(w.selected == ["b"])
        w.key(.down)
        w.key(.down)
        #expect(w.selected == ["c"])
    }

    @Test func heldArrowDownMovesPerRepeat() throws {
        var w = try Window("/x", ["a", "b", "c", "d"])
        w.key(.down)
        w.key(.down, repeated: true)
        w.key(.down, repeated: true)
        #expect(w.selected == ["c"])
    }

    @Test func arrowUpFilterFocusDoesNothing() throws {
        var w = try Window("/x", ["a", "b"])
        w.key(.up)
        #expect(w.state.focus == .filter)
        #expect(w.state.selection.isEmpty)
        #expect(w.effects.isEmpty)
    }

    @Test func arrowUpListFocusMovesSelectionUp() throws {
        var w = try Window("/x", ["a", "b", "c"])
        w.select("c")
        w.key(.up)
        #expect(w.selected == ["b"])
        #expect(w.state.focus == .list)
    }

    @Test func arrowUpListFocusFromRow1FocusesFilter() throws {
        var w = try Window("/x", ["a", "b"])
        w.type("a")
        w.key(.down)
        w.key(.up)
        #expect(w.state.focus == .filter)
        #expect(w.state.selection.isEmpty)
        #expect(w.state.filter == "a")
    }

    // MARK: F2, Cmd+C, Cmd+D, Cmd+Option+C, Cmd+Backspace

    @Test func itemCommandsFilterFocusUseTopItemAS2() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        let top = w.url("Pictures")
        #expect(w.state.commandTargets == [top])
        w.command(.copy)
        #expect(w.effects == [.perform(.copy, [top])])
        w.command(.duplicate)
        #expect(w.effects == [.perform(.duplicate, [top])])
        w.command(.copyPath)
        #expect(w.effects == [.perform(.copyPath, [top])])
        w.command(.trash)
        #expect(w.effects == [.perform(.trash, [top])])
        w.command(.rename)
        #expect(w.effects == [.startRename(top)])
    }

    @Test func itemCommandsFilterFocusWithEmptyFilterDoNothingAS2() throws {
        var w = try Window("/Users/hp", home)
        #expect(w.state.commandTargets.isEmpty)
        for command in [BrowserState.Command.rename, .copy, .duplicate, .copyPath, .trash] {
            w.command(command)
            #expect(w.effects.isEmpty)
        }
    }

    @Test func itemCommandsListFocusUseSelection() throws {
        var w = try Window("/x", ["src/", "a.txt", "b.txt"])
        w.select("a.txt", "b.txt")
        #expect(w.state.commandTargets == [w.url("a.txt"), w.url("b.txt")])
        w.command(.trash)
        #expect(w.effects == [.perform(.trash, [w.url("a.txt"), w.url("b.txt")])])
        w.command(.rename)
        #expect(w.effects.isEmpty)
        w.select("src")
        w.command(.rename)
        #expect(w.effects == [.startRename(w.url("src"))])
    }

    // MARK: Cmd+A

    @Test func selectAllFilterFocusSelectsVisibleRowsAndFocusesList() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.command(.selectAll)
        #expect(w.selected == ["Pictures", "proj", "Public", "plan.md"])
        #expect(w.state.focus == .list)
        #expect(w.state.filter == "p")
    }

    @Test func selectAllListFocusSelectsAllRows() throws {
        var w = try Window("/x", ["a", "b", "c"])
        w.key(.down)
        w.command(.selectAll)
        #expect(w.selected == ["a", "b", "c"])
        #expect(w.state.focus == .list)
    }

    // MARK: Cmd+[ and Cmd+]

    @Test func backAndForwardCommandsWalkHistory() throws {
        var w = try Window("/a", ["x"])
        w.navigate("/b")
        try w.arrive(["y"], in: "/b")
        w.navigate("/c")
        try w.arrive(["z"], in: "/c")
        w.command(.back)
        #expect(w.listed == "/b")
        try w.arrive(["y"], in: "/b")
        w.command(.back)
        try w.arrive(["x"], in: "/a")
        w.command(.forward)
        try w.arrive(["y"], in: "/b")
        #expect(w.directory == "/b")
        #expect(w.state.history.forward.map(\.path) == ["/c"])
        w.navigate("/d")
        try w.arrive([], in: "/d")
        #expect(w.state.history.forward.isEmpty)
        #expect(w.state.history.back.map(\.path) == ["/a", "/b"])
    }

    @Test func backWithEmptyHistoryDoesNothing() throws {
        var w = try Window("/a", ["x"])
        w.command(.back)
        #expect(w.effects.isEmpty)
        w.command(.forward)
        #expect(w.effects.isEmpty)
    }

    @Test func backDoesNotRestoreFilterAS7() throws {
        var w = try Window("/a", ["x", "y"])
        w.type("x")
        w.navigate("/b")
        try w.arrive([], in: "/b")
        w.command(.back)
        try w.arrive(["x", "y"], in: "/a")
        #expect(w.state.filter == "")
        #expect(w.state.focus == .filter)
    }

    @Test func backToVanishedDirectoryKeepsCurrentAS13() throws {
        var w = try Window("/a", ["x"])
        w.navigate("/b")
        try w.arrive(["y"], in: "/b")
        w.command(.back)
        w.send(.listingFailed(.notFound, sequence: w.sequence))
        #expect(w.hasMessage)
        #expect(w.directory == "/b")
        #expect(w.state.history.back.map(\.path) == ["/a"])
    }

    // MARK: Navigation clears filter

    @Test func navigationClearsFilterAndFocusesFilterAS7() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("proj")
        w.key(.enter)
        #expect(w.state.filter == "")
        #expect(w.state.focus == .loading)
        try w.arrive(["src/"], in: "/Users/hp/proj")
        #expect(w.state.focus == .filter)
        #expect(w.state.selection.isEmpty)
        #expect(w.directory == "/Users/hp/proj")
    }

    // MARK: Loading

    @Test func loadingReplaysQueuedKeys() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/Volumes/x")
        w.type("p/")
        #expect(w.listed == nil)
        try w.arrive(["data/", "pdfs/", "photos/"], in: "/Volumes/x")
        #expect(w.listed == "/Volumes/x/pdfs")
        #expect(w.state.focus == .loading)
    }

    @Test func loadingCarriesQueueIntoNextListing() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/v")
        w.type("p/s/")
        try w.arrive(["photos/", "x/"], in: "/v")
        #expect(w.listed == "/v/photos")
        try w.arrive(["src/", "y/"], in: "/v/photos")
        #expect(w.listed == "/v/photos/src")
    }

    @Test func loadingIgnoresStaleAnswerBySequence() throws {
        var w = try Window("/start", ["s"])
        w.navigate("/a")
        let first = w.sequence
        w.navigate("/b")
        let second = w.sequence
        w.navigate("/a")
        let third = w.sequence
        #expect(Set([first, second, third]).count == 3)
        w.send(.itemsArrived(try items(["old"], in: "/a"), order: ItemSortOrder(), sequence: first))
        #expect(w.state.focus == .loading)
        #expect(w.directory == "/start")
        w.send(.itemsArrived(try items(["new"], in: "/a"), order: ItemSortOrder(), sequence: third))
        w.send(.itemsArrived(try items(["b"], in: "/b"), order: ItemSortOrder(), sequence: second))
        #expect(w.directory == "/a")
        #expect(w.visible == ["new"])
    }

    @Test func loadingQueueKeepsFirst64Keys() throws {
        var w = try Window("/start", ["s"])
        w.navigate("/a")
        w.type(String(repeating: "a", count: 70))
        try w.arrive(["x"], in: "/a")
        #expect(w.state.filter == String(repeating: "a", count: 64))
    }

    @Test func loadingEscapeCancelsAndStaysAS28() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/Users/hp/proj")
        let sequence = w.sequence
        w.key(.escape)
        #expect(w.effects == [.cancelListing])
        #expect(w.directory == "/Users/hp")
        #expect(w.state.focus == .filter)
        #expect(w.state.history.back.isEmpty)
        w.send(.itemsArrived(try items(["late"], in: "/Users/hp/proj"), order: ItemSortOrder(), sequence: sequence))
        #expect(w.directory == "/Users/hp")
    }

    @Test func loadingHasNoCommandTargetsOrPreview() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("proj")
        w.navigate("/elders")
        #expect(w.state.commandTargets.isEmpty)
        #expect(w.state.previewTarget == nil)
        w.command(.trash)
        #expect(w.effects.isEmpty)
    }

    @Test func listingNoPermissionShowsMessageInNewDirectoryR12() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/private/var/root")
        w.send(.listingFailed(.noPermission, sequence: w.sequence))
        #expect(w.directory == "/private/var/root")
        #expect(w.state.items.isEmpty)
        #expect(w.state.emptyText == BrowserState.noPermissionText)
        #expect(w.state.focus == .filter)
        #expect(w.state.history.back.map(\.path) == ["/Users/hp"])
    }

    @Test func listingNotFoundKeepsOldDirectoryAndDropsQueue() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/weg")
        w.type("x")
        w.send(.listingFailed(.notFound, sequence: w.sequence))
        #expect(w.hasMessage)
        #expect(w.directory == "/Users/hp")
        #expect(w.state.items.count == home.count)
        #expect(w.state.filter == "")
        #expect(w.state.focus == .filter)
        #expect(w.state.history.back.isEmpty)
    }

    @Test func listingFailureWithStaleSequenceIsIgnored() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/a")
        let stale = w.sequence
        w.navigate("/b")
        w.send(.listingFailed(.notFound, sequence: stale))
        #expect(w.effects.isEmpty)
        #expect(w.state.focus == .loading)
    }

    // MARK: Mouse selection

    @Test func userSelectedRowFocusesListAndKeepsFilterAS25() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        #expect(w.visible.dropFirst(2).first == "Public")
        let row3 = w.url("Public")
        w.send(.userSelected([row3]))
        #expect(w.state.focus == .list)
        #expect(w.state.filter == "p")
        #expect(w.state.commandTargets == [row3])
        w.type(" ")
        #expect(w.effects == [.quickLook([row3])])
    }

    @Test func userSelectedNothingClearsSelectionAndFocusesFilterAS25() throws {
        var w = try Window("/x", ["a", "b"])
        w.select("b")
        w.send(.userSelected([]))
        #expect(w.state.selection.isEmpty)
        #expect(w.state.focus == .filter)
    }

    // MARK: Targets

    @Test func commandTargetsPerFocusAS2() throws {
        var w = try Window("/Users/hp", home)
        #expect(w.state.commandTargets.isEmpty)
        w.type("p")
        #expect(w.state.commandTargets == [w.url("Pictures")])
        w.select("proj", "plan.md")
        #expect(w.state.commandTargets == [w.url("proj"), w.url("plan.md")])
    }

    @Test func previewFollowsTopRowInFilterAndSelectionInListAS25() throws {
        var w = try Window("/Users/hp", home)
        #expect(w.state.previewTarget == w.url("Desktop"))
        w.type("pu")
        #expect(w.state.previewTarget == w.url("Public"))
        w.select("notes.txt")
        #expect(w.state.previewTarget == w.url("notes.txt"))
        w.type("zzz")
        w.key(.escape)
        w.type("zzz")
        #expect(w.state.previewTarget == nil)
    }

    // MARK: Empty list texts

    @Test func emptyTextsR11() throws {
        var w = try Window("/x", [])
        #expect(w.state.emptyText == BrowserState.emptyFolderText)
        w = try Window("/x", ["a"])
        #expect(w.state.emptyText == nil)
        w.type("zzz")
        #expect(w.state.emptyText == BrowserState.noMatchesText)
    }

    // MARK: Sorting

    @Test func sortByDateTwiceShowsNewestFirstAndSelectionFollowsItemR9() throws {
        let day = { (n: Double) in Date(timeIntervalSince1970: n * 86_400) }
        let list = try items(["src/", "a.txt", "b.txt", "c.txt"], in: "/x", modified: [day(1), day(3), day(1), day(2)])
        var w = Window("/x", items: list)
        w.type("t")
        w.select("a.txt")
        /// Clicks a column header and delivers the relisting the shell sorted on its background task.
        func sort(_ column: ItemSortOrder.Column) {
            let order = w.state.sortOrder.toggled(column)
            w.send(.sortBy(column))
            #expect(w.effects == [.saveSortOrder(order, for: dir("/x")), .list(dir("/x"), sequence: w.sequence)])
            #expect(w.state.focus == .list)
            w.arrive(ItemSorter.sorted(list, by: order), order: order)
        }
        sort(.modified)
        sort(.modified)
        #expect(w.state.sortOrder == ItemSortOrder(column: .modified, ascending: false))
        #expect(w.visible == ["a.txt", "c.txt", "b.txt"])
        #expect(w.selected == ["a.txt"])
        #expect(w.state.filter == "t")
        #expect(w.state.focus == .list)
        #expect(w.state.history.back.isEmpty)
        sort(.name)
        #expect(w.visible == ["a.txt", "b.txt", "c.txt"])
        #expect(w.selected == ["a.txt"])
    }

    @Test func sortOrderComesWithListing() throws {
        var w = try Window("/a", ["x"])
        w.navigate("/b")
        w.arrive(try items(["y"], in: "/b"), order: ItemSortOrder(column: .size, ascending: false))
        #expect(w.state.sortOrder == ItemSortOrder(column: .size, ascending: false))
    }

    // MARK: Refresh (R13, AS12, AS13)

    @Test func refreshKeepsFilterFocusAndSelectionAS12() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("proj")
        w.send(.refresh)
        #expect(w.listed == "/Users/hp")
        #expect(w.state.focus == .list)
        try w.arrive(["Music/", "Pictures/", "proj/", "Public/", "plan.md"], in: "/Users/hp")
        #expect(w.state.filter == "p")
        #expect(w.state.focus == .list)
        #expect(w.selected == ["proj"])
        #expect(w.state.history.back.isEmpty)
    }

    @Test func refreshMovesSelectionToSameRowWhenItemIsGoneAS12() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("proj")
        w.send(.refresh)
        try w.arrive(["Desktop/", "Pictures/", "Public/", "plan.md"], in: "/Users/hp")
        #expect(w.selected == ["Public"])
        #expect(w.state.focus == .list)
    }

    @Test func refreshOfVanishedDirectoryGoesToParentAS13() throws {
        var w = try Window("/Users/hp/proj/weg", ["a"])
        w.send(.refresh)
        w.send(.listingFailed(.notFound, sequence: w.sequence))
        #expect(w.listed == "/Users/hp/proj")
        w.send(.listingFailed(.notFound, sequence: w.sequence))
        #expect(w.listed == "/Users/hp")
        try w.arrive(["proj/"], in: "/Users/hp")
        #expect(w.directory == "/Users/hp")
        #expect(w.hasMessage)
    }

    @Test func refreshesDuringListingGiveOneRelistingAfterwardsKTD7() throws {
        var w = try Window("/Users/hp", home)
        w.send(.refresh)
        #expect(w.listed == "/Users/hp")
        w.send(.refresh, .refresh)
        #expect(w.effects.isEmpty)
        try w.arrive(home, in: "/Users/hp")
        #expect(w.effects == [.list(dir("/Users/hp"), sequence: w.sequence)])
        try w.arrive(home, in: "/Users/hp")
        #expect(w.effects.isEmpty)
    }

    @Test func refreshDuringLoadingRelistsNewDirectoryAfterwardsKTD7() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/Users/hp/proj")
        w.send(.refresh)
        #expect(w.effects.isEmpty)
        try w.arrive(["src/"], in: "/Users/hp/proj")
        #expect(w.listed == "/Users/hp/proj")
        #expect(w.state.focus == .filter)
    }

    @Test func escapeDuringLoadingDropsQueuedRefreshKTD7() throws {
        var w = try Window("/Users/hp", home)
        w.navigate("/Users/hp/proj")
        w.send(.refresh)
        w.key(.escape)
        w.send(.refresh)
        #expect(w.listed == "/Users/hp")
        try w.arrive(home, in: "/Users/hp")
        #expect(w.effects.isEmpty)
    }

    // MARK: Navigate with selection

    @Test func navigateWithSelectionSelectsItemAfterArrival() throws {
        var w = try Window("/a", ["x"])
        w.send(.navigate(dir("/Users/hp"), select: "plan.md"))
        #expect(w.state.focus == .loading)
        try w.arrive(home, in: "/Users/hp")
        #expect(w.selected == ["plan.md"])
        #expect(w.state.focus == .list)
        #expect(w.effects == [.scrollTo(w.url("plan.md"))])
    }

    @Test func navigateToShownDirectoryRefreshesAndSelects() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.send(.navigate(dir("/Users/hp/"), select: "plan2.md"))
        #expect(w.effects == [.list(dir("/Users/hp"), sequence: w.sequence)])
        #expect(w.state.focus == .filter)
        #expect(w.state.filter == "p")
        try w.arrive(home + ["plan2.md"], in: "/Users/hp")
        #expect(w.selected == ["plan2.md"])
        #expect(w.state.focus == .list)
        #expect(w.state.filter == "p")
        #expect(w.effects == [.scrollTo(w.url("plan2.md"))])
        #expect(w.state.history.back.isEmpty)
    }

    @Test func navigateWithSelectionSkipsItemHiddenByFilterAB5() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.send(.navigate(dir("/Users/hp"), select: "zzz.txt"))
        try w.arrive(home + ["zzz.txt"], in: "/Users/hp")
        #expect(w.selected.isEmpty)
        #expect(w.state.focus == .filter)
        #expect(!w.state.commandTargets.contains(w.url("zzz.txt")))
    }

    /// A requested dot-name with an empty filter sets the filter to `.` so it shows and is selected.
    @Test func navigateWithSelectionOfDotNameShowsHiddenItems() throws {
        var w = try Window("/Users/hp", home)
        w.send(.navigate(dir("/Users/hp"), select: ".hidden"))
        try w.arrive(home + [".hidden"], in: "/Users/hp")
        #expect(w.state.filter == ".")
        #expect(w.selected == [".hidden"])
        #expect(w.effects == [.scrollTo(w.url(".hidden"))])
        var v = try Window("/a", ["x"])
        v.send(.navigate(dir("/Users/hp"), select: ".zshrc"))
        try v.arrive(home + [".zshrc"], in: "/Users/hp")
        #expect(v.state.filter == ".")
        #expect(v.selected == [".zshrc"])
    }

    /// Renaming under a filter to a name the filter hides leaves nothing selected, not the neighbor.
    @Test func renameHiddenByFilterClearsSelection() throws {
        var w = try Window("/Users/hp", home)
        w.type("p")
        w.select("plan.md")
        w.send(.navigate(dir("/Users/hp"), select: "zzz.md"))
        try w.arrive(home.filter { $0 != "plan.md" } + ["zzz.md"], in: "/Users/hp")
        #expect(w.selected.isEmpty)
        #expect(w.state.focus == .filter)
    }

    @Test func navigateToShownDirectoryDuringRefreshSelectsAfterQueuedRelisting() throws {
        var w = try Window("/Users/hp", home)
        w.send(.refresh)
        w.send(.navigate(dir("/Users/hp"), select: "new.txt"))
        #expect(w.effects.isEmpty)
        try w.arrive(home, in: "/Users/hp")
        #expect(w.effects == [.list(dir("/Users/hp"), sequence: w.sequence)])
        #expect(w.selected.isEmpty)
        try w.arrive(home + ["new.txt"], in: "/Users/hp")
        #expect(w.selected == ["new.txt"])
        #expect(w.effects == [.scrollTo(w.url("new.txt"))])
    }

    @Test func refreshOfVanishedDirectoryIntoUnreadableParentKeepsMessageAS13() throws {
        var w = try Window("/Users/hp/proj/weg", ["a"])
        w.send(.refresh)
        w.send(.listingFailed(.notFound, sequence: w.sequence))
        w.send(.listingFailed(.noPermission, sequence: w.sequence))
        #expect(w.directory == "/Users/hp/proj")
        #expect(w.state.emptyText == BrowserState.noPermissionText)
        #expect(w.hasMessage)
    }

    // MARK: Benchmark (KTD21)

    #if !DEBUG
    @Test(arguments: [(10_000, 2.0), (100_000, 20.0)])
    func benchmarkKeyAndItems(count: Int, budget: Double) {
        let list = (0..<count).map { FileItem(url: URL(filePath: "/x/Bestand-\($0) verslag.txt"), values: URLResourceValues()) }
        let clock = ContinuousClock()
        let ms = { (d: Duration) in Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15 }
        var arrive = Double.infinity, key = Double.infinity, refresh = Double.infinity
        for _ in 0..<10 {
            var w = Window("/x", items: [])
            w.navigate("/y")
            let seq = w.sequence
            arrive = min(arrive, ms(clock.measure { _ = w.state.handle(.itemsArrived(list, order: ItemSortOrder(), sequence: seq)) }))
            key = min(key, ms(clock.measure { _ = w.state.handle(.key(.text("b"))) }))
            w.select("Bestand-5000 verslag.txt")
            let refreshSeq = { if case let .list(_, s) = w.state.handle(.refresh).first! { s } else { 0 } }()
            refresh = min(refresh, ms(clock.measure { _ = w.state.handle(.itemsArrived(list, order: ItemSortOrder(), sequence: refreshSeq)) }))
        }
        print("BrowserState \(count) items: arrive \(arrive) ms, key \(key) ms, refresh \(refresh) ms")
        #expect(arrive < budget)
        #expect(key < budget)
        #expect(refresh < budget)
    }
    #endif
}
