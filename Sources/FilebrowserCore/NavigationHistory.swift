import Foundation

/// Back and forward stacks of one window (R20).
public struct NavigationHistory: Sendable, Hashable {
    public private(set) var back: [URL] = []
    public private(set) var forward: [URL] = []

    public init() {}

    /// Records leaving `current` for a new directory; drops the forward stack.
    public mutating func visit(from current: URL) {
        back.append(current)
        forward = []
    }

    /// Steps back from `current`; does nothing when there is no way back.
    public mutating func goBack(from current: URL) {
        guard back.popLast() != nil else { return }
        forward.append(current)
    }

    /// Steps forward from `current`; does nothing when there is no way forward.
    public mutating func goForward(from current: URL) {
        guard forward.popLast() != nil else { return }
        back.append(current)
    }
}
