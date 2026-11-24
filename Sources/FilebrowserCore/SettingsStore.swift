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

    public init(defaults: UserDefaults = .standard, center: NotificationCenter = .default) {}

    /// Favorite directories in display order.
    public var favorites: [URL] { [] }

    /// Appends `url` unless it is already a favorite.
    public func addFavorite(_ url: URL) {}

    /// Removes `url` from the favorites.
    public func removeFavorite(_ url: URL) {}

    /// The stored sort order for `directory`, or nil when none (or an unreadable one) is stored.
    public func sortOrder<T: Codable>(for directory: URL, as type: T.Type) -> T? { nil }

    /// Stores the sort order for `directory`.
    public func setSortOrder<T: Codable>(_ order: T, for directory: URL) {}

    /// The global hotkey.
    public var hotkey: Hotkey {
        get { Hotkey(keyCode: 0, modifiers: 0) }
        set {}
    }
}
