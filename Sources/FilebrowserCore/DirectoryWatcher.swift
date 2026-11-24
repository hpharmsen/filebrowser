import Foundation

/// Reports changes to a directory's direct contents, or its disappearance, via FSEvents.
public final class DirectoryWatcher: @unchecked Sendable {
    /// What happened to the watched directory.
    public enum Event: Sendable, Equatable { case changed, gone }

    public init(url: URL, interval: Duration = .seconds(0.5), handler: @escaping @Sendable (Event) -> Void) {}

    /// Starts watching.
    public func start() {}

    /// Stops watching; no events are delivered afterwards.
    public func stop() {}
}
