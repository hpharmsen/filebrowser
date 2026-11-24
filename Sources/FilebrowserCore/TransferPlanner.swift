import Darwin
import Foundation

/// Where an item lives on disk: its volume and file ID (AS14).
public struct ItemIdentity: Hashable, Sendable {
    public let volume: UInt64
    public let file: UInt64

    public init(volume: UInt64, file: UInt64) {
        self.volume = volume
        self.file = file
    }
}

/// Decides per item whether a transfer copies, moves, skips or refuses it (R39, R42, AS14).
public struct TransferPlanner: Sendable {
    /// The identity of an item, following a symlink at the item itself or not; nil when it does not exist.
    public typealias Identify = @Sendable (_ url: URL, _ followLink: Bool) -> ItemIdentity?

    /// What the user asked for: Cmd+V, Cmd+Option+V, or a drag with or without Option.
    public enum Request: Equatable, Sendable { case copy, move, drag(option: Bool) }

    /// What happens to one item.
    public enum Decision: Equatable, Sendable { case copy, duplicate, move, moveAcrossVolumes, skip, refuse }

    /// One source with its decision.
    public struct Step: Equatable, Sendable {
        public let source: URL
        public let decision: Decision
    }

    let identify: Identify

    public init(identify: @escaping Identify = TransferPlanner.systemIdentify) {
        self.identify = identify
    }

    /// Volume and inode via `stat` or `lstat`.
    public static let systemIdentify: Identify = { _, _ in nil }

    /// The decision for each source when transferred into `destination`.
    public func plan(_ sources: [URL], into destination: URL, request: Request) -> [Step] {
        sources.map { Step(source: $0, decision: .copy) }
    }

    /// Whether `item` is `directory` itself or lies anywhere inside it; such a directory may not be replaced.
    public func contains(_ directory: URL, _ item: URL) -> Bool {
        false
    }
}
