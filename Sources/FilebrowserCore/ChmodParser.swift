import Foundation

/// Why a chmod input was rejected (R32).
public enum ChmodError: Error, Equatable, Sendable {
    case empty, invalid
}

/// Turns chmod(1) input, octal or symbolic, into a new mode (R32, AS20).
public enum ChmodParser {
    /// The permission bits after applying `text` to `mode`.
    public static func apply(_ text: String, to mode: mode_t, umask: mode_t, isDirectory: Bool = false) throws(ChmodError) -> mode_t {
        mode
    }
}
