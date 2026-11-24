import Foundation

/// Expands `~` and Tab-completes a typed path (R3, R4).
public struct PathCompleter: Sendable {
    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    /// The typed text with a leading `~` replaced by the home directory.
    public func expand(_ text: String) -> String { text }

    /// The typed text with its last component completed, in the user's own spelling.
    public func complete(_ text: String) -> String { text }
}
