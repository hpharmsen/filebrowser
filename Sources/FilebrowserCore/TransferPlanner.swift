import Darwin
import Foundation

/// Where an item lives on disk: its volume and file ID (AS14).
public struct ItemIdentity: Hashable, Sendable {
    public let volume: UInt64
    public let file: UInt64
}

/// Decides per item whether a transfer copies, moves, skips or refuses it (R39, R42, AS14).
public struct TransferPlanner: Sendable {
    /// The identity of an item, following a symlink at the item itself or not; nil when it does not exist.
    public typealias Identify = @Sendable (_ url: URL, _ followLink: Bool) -> ItemIdentity?

    /// What the user asked for: Cmd+V, Cmd+Option+V, or a drag with or without Option.
    public enum Request: Equatable, Sendable { case copy, move, drag(option: Bool) }

    /// What happens to one item.
    public enum Decision: Equatable, Sendable {
        case copy, duplicate, move, moveAcrossVolumes, skip, refuse

        public var isMove: Bool { self == .move || self == .moveAcrossVolumes }
    }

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
    public static let systemIdentify: Identify = { url, follow in
        var info = stat()
        guard (follow ? stat(url.path, &info) : lstat(url.path, &info)) == 0 else { return nil }
        // `dev_t` is signed; a negative device number would trap in a plain conversion to UInt64.
        return ItemIdentity(volume: UInt64(UInt32(bitPattern: info.st_dev)), file: info.st_ino)
    }

    /// The decision for each source when transferred into `destination`.
    public func plan(_ sources: [URL], into destination: URL, request: Request) -> [Step] {
        let target = identify(destination, true)
        return sources.map { source in
            let item = identify(source, false)
            let sameVolume = item?.volume == target?.volume
            let move = switch request {
            case .copy: false
            case .move: true
            case .drag(let option): !option && sameVolume
            }
            let decision: Decision =
                if let item, ancestry(of: destination, followFirst: true).contains(item) { .refuse }
                else if let target, identify(parent(of: source), true) == target { move ? .skip : .duplicate }
                else if move { sameVolume ? .move : .moveAcrossVolumes }
                else { .copy }
            return Step(source: source, decision: decision)
        }
    }

    /// Whether `item` is `directory` itself or lies anywhere inside it; such a directory may not be replaced.
    public func contains(_ directory: URL, _ item: URL) -> Bool {
        guard let directory = identify(directory, false) else { return false }
        return ancestry(of: item, followFirst: false).contains(directory)
    }

    /// The parent directory of an item with symlinks resolved, so its textual parents are its real ones.
    private func parent(of url: URL) -> URL {
        url.standardizedFileURL.deletingLastPathComponent().resolvingSymlinksInPath()
    }

    /// The identities of an item and every directory above it, up to the root.
    private func ancestry(of url: URL, followFirst: Bool) -> [ItemIdentity] {
        var ids = [identify(url, followFirst)].compactMap(\.self)
        var current = parent(of: followFirst ? url.resolvingSymlinksInPath() : url)
        while true {
            if let id = identify(current, true) { ids.append(id) }
            guard current.path != "/" else { return ids }
            current = current.deletingLastPathComponent()
        }
    }
}
