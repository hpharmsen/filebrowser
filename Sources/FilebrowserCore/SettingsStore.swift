import Foundation

/// A global hotkey in Carbon terms (virtual key code plus Carbon modifier mask).
public struct Hotkey: Codable, Equatable, Sendable {
    public var keyCode: UInt32
    public var modifiers: UInt32

    public static let control: UInt32 = 0x1000
    public static let option: UInt32 = 0x0800
    public static let command: UInt32 = 0x0100

    /// Ctrl+Option+Cmd+F (KTD12).
    public static let standard = Hotkey(keyCode: 3, modifiers: control | option | command)

    public init(keyCode: UInt32, modifiers: UInt32) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }
}

/// Persists favorites, per-directory sort order and the hotkey, and announces every change.
@MainActor public final class SettingsStore {
    /// What changed; sent in `userInfo[SettingsStore.changeKey]`.
    public enum Change: String, Sendable { case favorites, sortOrder, hotkey }

    public nonisolated static let didChange = Notification.Name("SettingsStoreDidChange")
    public nonisolated static let changeKey = "change"

    private let defaults: UserDefaults
    private let center: NotificationCenter

    public init(defaults: UserDefaults = .standard, center: NotificationCenter = .default) {
        self.defaults = defaults
        self.center = center
    }

    /// Favorite directories in display order.
    public var favorites: [URL] {
        favoritePaths.map { URL(filePath: $0, directoryHint: .isDirectory) }
    }

    /// Appends `url` unless it is already a favorite.
    public func addFavorite(_ url: URL) {
        let path = Self.key(url)
        guard !favoritePaths.contains(path) else { return }
        favoritePaths.append(path)
    }

    /// Removes `url` from the favorites.
    public func removeFavorite(_ url: URL) {
        let path = Self.key(url)
        guard favoritePaths.contains(path) else { return }
        favoritePaths.removeAll { $0 == path }
    }

    /// The stored sort order for `directory`, or nil when none (or an unreadable one) is stored.
    public func sortOrder<T: Codable>(for directory: URL, as type: T.Type) -> T? {
        sortOrders[Self.key(directory)].flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    /// Stores the sort order for `directory`.
    public func setSortOrder<T: Codable>(_ order: T, for directory: URL) {
        var orders = sortOrders
        orders[Self.key(directory)] = Self.encode(order)
        store(orders, Keys.sortOrders, .sortOrder)
    }

    /// The global hotkey.
    public var hotkey: Hotkey {
        get { defaults.data(forKey: Keys.hotkey).flatMap { try? JSONDecoder().decode(Hotkey.self, from: $0) } ?? .standard }
        set { if newValue != hotkey { store(Self.encode(newValue), Keys.hotkey, .hotkey) } }
    }

    private enum Keys {
        static let favorites = "favorites", sortOrders = "sortOrders", hotkey = "hotkey"
    }

    private var favoritePaths: [String] {
        get { defaults.array(forKey: Keys.favorites) as? [String] ?? [] }
        set { store(newValue, Keys.favorites, .favorites) }
    }

    private var sortOrders: [String: Data] {
        defaults.dictionary(forKey: Keys.sortOrders) as? [String: Data] ?? [:]
    }

    /// Writes `value` and posts one notification, unless the stored value is already equal.
    private func store<V: Equatable>(_ value: V, _ key: String, _ change: Change) {
        guard defaults.object(forKey: key) as? V != value else { return }
        defaults.set(value, forKey: key)
        center.post(name: Self.didChange, object: self, userInfo: [Self.changeKey: change.rawValue])
    }

    private static func key(_ url: URL) -> String { url.standardizedFileURL.path }

    private static func encode<T: Encodable>(_ value: T) -> Data {
        let encoder = JSONEncoder()
        // Stable bytes for equal values, so `store` skips writing an unchanged value.
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(value)) ?? Data()
    }
}
