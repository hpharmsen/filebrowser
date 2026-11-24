import Foundation
import Testing
@testable import FilebrowserCore

/// Isolated UserDefaults suite that is wiped when the test ends.
final class TestDefaults {
    let name = "fbtest-\(UUID().uuidString)"
    let defaults: UserDefaults

    init() { defaults = UserDefaults(suiteName: name)! }

    deinit { defaults.removePersistentDomain(forName: name) }
}

/// Collects the change kinds a store announces.
final class ChangeRecorder: @unchecked Sendable {
    let center = NotificationCenter()
    private(set) var changes: [String] = []
    private var token: NSObjectProtocol?

    init() {
        token = center.addObserver(forName: SettingsStore.didChange, object: nil, queue: nil) { [unowned self] note in
            changes.append(note.userInfo?[SettingsStore.changeKey] as? String ?? "?")
        }
    }
}

/// Stand-in for the sort type from ItemSorter.
private struct Order: Codable, Equatable {
    var column: String
    var ascending: Bool
}

@MainActor @Suite struct SettingsStoreTests {
    let home = URL(filePath: "/Users/hp", directoryHint: .isDirectory)
    let downloads = URL(filePath: "/Users/hp/Downloads", directoryHint: .isDirectory)
    let docs = URL(filePath: "/Users/hp/Documents", directoryHint: .isDirectory)
    let storage = TestDefaults()

    func store(_ center: NotificationCenter = NotificationCenter()) -> SettingsStore {
        SettingsStore(defaults: storage.defaults, center: center)
    }

    // MARK: Sort order (AE10)

    @Test func sortOrderIsRememberedPerDirectory() {
        let s = store()
        s.setSortOrder(Order(column: "modified", ascending: false), for: downloads)
        #expect(s.sortOrder(for: downloads, as: Order.self) == Order(column: "modified", ascending: false))
        #expect(s.sortOrder(for: home, as: Order.self) == nil)
    }

    @Test func sortOrderKeyIsStandardizedPath() {
        let s = store()
        s.setSortOrder(Order(column: "size", ascending: true), for: downloads)
        let sameDir = URL(filePath: "/Users/hp/Documents/../Downloads/")
        #expect(s.sortOrder(for: sameDir, as: Order.self) == Order(column: "size", ascending: true))
    }

    @Test func sortOrderCanBeOverwritten() {
        let s = store()
        s.setSortOrder(Order(column: "modified", ascending: false), for: downloads)
        s.setSortOrder(Order(column: "name", ascending: true), for: downloads)
        #expect(s.sortOrder(for: downloads, as: Order.self) == Order(column: "name", ascending: true))
    }

    // MARK: Favorites (R27, AS23)

    @Test func favoritesAppendDedupeAndRemove() {
        let s = store()
        s.addFavorite(downloads)
        s.addFavorite(home)
        s.addFavorite(downloads)
        #expect(s.favorites.map(\.path) == [downloads.path, home.path])
        s.removeFavorite(downloads)
        #expect(s.favorites.map(\.path) == [home.path])
    }

    @Test func favoriteDedupeIgnoresTrailingSlashAndDots() {
        let s = store()
        s.addFavorite(downloads)
        s.addFavorite(URL(filePath: "/Users/hp/./Downloads/"))
        #expect(s.favorites.count == 1)
    }

    @Test func removingUnknownFavoriteChangesNothing() {
        let s = store()
        s.addFavorite(home)
        s.removeFavorite(docs)
        #expect(s.favorites.map(\.path) == [home.path])
    }

    // MARK: Persistence

    @Test func newStoreReadsEverythingBack() {
        let s = store()
        s.addFavorite(docs)
        s.addFavorite(downloads)
        s.setSortOrder(Order(column: "modified", ascending: false), for: downloads)
        s.hotkey = Hotkey(keyCode: 11, modifiers: Hotkey.command | Hotkey.option)

        let fresh = store()
        #expect(fresh.favorites.map(\.path) == [docs.path, downloads.path])
        #expect(fresh.sortOrder(for: downloads, as: Order.self) == Order(column: "modified", ascending: false))
        #expect(fresh.hotkey == Hotkey(keyCode: 11, modifiers: 0x0100 | 0x0800))
    }

    // MARK: Notifications (KTD14)

    @Test func eachChangePostsExactlyOneNotification() {
        let rec = ChangeRecorder()
        let s = store(rec.center)
        s.addFavorite(home)
        s.removeFavorite(home)
        s.setSortOrder(Order(column: "size", ascending: false), for: downloads)
        s.hotkey = Hotkey(keyCode: 1, modifiers: Hotkey.control)
        #expect(rec.changes == ["favorites", "favorites", "sortOrder", "hotkey"])
    }

    @Test func noNotificationWhenNothingChanges() {
        let rec = ChangeRecorder()
        let s = store(rec.center)
        s.addFavorite(home)
        s.addFavorite(home)
        s.removeFavorite(docs)
        s.setSortOrder(Order(column: "size", ascending: false), for: downloads)
        s.setSortOrder(Order(column: "size", ascending: false), for: downloads)
        s.hotkey = s.hotkey
        #expect(rec.changes == ["favorites", "sortOrder"])
    }

    @Test func notificationObjectIsTheStore() {
        let center = NotificationCenter()
        let s = store(center)
        nonisolated(unsafe) var sender: AnyObject?
        let token = center.addObserver(forName: SettingsStore.didChange, object: nil, queue: nil) { sender = $0.object as AnyObject? }
        s.addFavorite(home)
        center.removeObserver(token)
        #expect(sender === s)
    }

    // MARK: Defaults and corruption

    @Test func emptyDefaultsGiveNoFavoritesAndStandardHotkey() {
        let s = store()
        #expect(s.favorites.isEmpty)
        #expect(s.hotkey == Hotkey(keyCode: 3, modifiers: 0x1000 | 0x0800 | 0x0100))
        #expect(s.hotkey == .standard)
    }

    @Test func corruptValuesFallBackToDefaults() {
        let d = storage.defaults
        // Seed every key the store might use with junk of the wrong type, then with invalid JSON.
        let s0 = store()
        s0.addFavorite(home)
        s0.setSortOrder(Order(column: "name", ascending: true), for: downloads)
        s0.hotkey = Hotkey(keyCode: 9, modifiers: 0)
        let keys = d.persistentDomain(forName: storage.name)?.keys.map { $0 } ?? []
        #expect(!keys.isEmpty)

        for junk: Any in [42, Data("{not json".utf8), ["x": 1], "text"] {
            for key in keys { d.set(junk, forKey: key) }
            let s = store()
            #expect(s.favorites.isEmpty)
            #expect(s.sortOrder(for: downloads, as: Order.self) == nil)
            #expect(s.hotkey == .standard)
        }
    }

    @Test func storedSortOrderOfOtherTypeGivesNil() {
        let s = store()
        s.setSortOrder("not an order", for: downloads)
        #expect(s.sortOrder(for: downloads, as: Order.self) == nil)
    }
}
