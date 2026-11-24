import Foundation

/// Back and forward stacks of one window (R20).
public struct NavigationHistory: Sendable, Hashable {
    public private(set) var back: [URL] = []
    public private(set) var forward: [URL] = []

    public init() {}

    /// Records leaving `current` for a new directory; drops the forward stack.
    public mutating func visit(from current: URL) {}

    /// Steps back from `current` and returns the directory to show.
    public mutating func goBack(from current: URL) -> URL? { nil }

    /// Steps forward from `current` and returns the directory to show.
    public mutating func goForward(from current: URL) -> URL? { nil }
}
