import CoreServices
import Foundation

/// Reports changes to a directory's children and grandchildren, or its disappearance, via FSEvents.
/// Thread-safety: all mutable state lives on `queue`; the handler is called there too and must not call `stop()`.
/// The stream retains the watcher, so the owner must call `stop()` to release it.
public final class DirectoryWatcher: @unchecked Sendable {
    /// What happened to the watched directory.
    public enum Event: Sendable, Equatable { case changed, gone }

    private let url: URL
    private let interval: Duration
    private let handler: @Sendable (Event) -> Void
    private let queue = DispatchQueue(label: "DirectoryWatcher")
    private var root = ""
    private var stream: FSEventStreamRef?
    private var lastChange: ContinuousClock.Instant?
    private var trailing: DispatchWorkItem?

    public init(url: URL, interval: Duration = .seconds(0.5), handler: @escaping @Sendable (Event) -> Void) {
        self.url = url
        self.interval = interval
        self.handler = handler
    }

    /// Starts watching; reports `.gone` right away if the directory does not exist.
    public func start() {
        queue.sync {
            guard stream == nil else { return }
            // FSEvents reports canonical paths (/private/var, not /var), so compare against realpath.
            guard let real = realpath(url.path, nil) else { return handler(.gone) }
            root = String(cString: real)
            free(real)
            var context = FSEventStreamContext(
                version: 0, info: Unmanaged.passUnretained(self).toOpaque(),
                retain: { UnsafeRawPointer(Unmanaged<DirectoryWatcher>.fromOpaque($0!).retain().toOpaque()) },
                release: { Unmanaged<DirectoryWatcher>.fromOpaque($0!).release() },
                copyDescription: nil)
            let flags = kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagWatchRoot
                | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagNoDefer
            stream = FSEventStreamCreate(
                nil, { _, info, _, paths, _, _ in
                    let watcher = Unmanaged<DirectoryWatcher>.fromOpaque(info!).takeUnretainedValue()
                    watcher.handle(Unmanaged<CFArray>.fromOpaque(paths).takeUnretainedValue() as! [String])
                },
                &context, [root] as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.2,
                FSEventStreamCreateFlags(flags))
            guard let stream else { return handler(.gone) }
            FSEventStreamSetDispatchQueue(stream, queue)
            FSEventStreamStart(stream)
        }
    }

    /// Stops watching; no events are delivered afterwards, not even a pending one.
    public func stop() { queue.sync(execute: stopStream) }

    private func stopStream() {
        trailing?.cancel()
        trailing = nil
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    private func handle(_ paths: [String]) {
        guard stream != nil else { return }
        guard FileManager.default.fileExists(atPath: root) else {
            stopStream()
            return handler(.gone)
        }
        let prefix = root.hasSuffix("/") ? root : root + "/"
        // Depth 1 and 2 count: a grandchild changes its parent's modification date, which the list shows.
        let relevant = paths.contains { $0 == root || ($0.hasPrefix(prefix) && $0.dropFirst(prefix.count).split(separator: "/").count <= 2) }
        if relevant { noteChange() }
    }

    /// Delivers `.changed` at most once per interval, with one trailing delivery for changes inside the window.
    private func noteChange() {
        guard trailing == nil else { return }
        let elapsed = lastChange.map { ContinuousClock.now - $0 } ?? interval
        guard elapsed < interval else { return deliverChange() }
        let item = DispatchWorkItem { [self] in
            trailing = nil
            deliverChange()
        }
        trailing = item
        queue.asyncAfter(deadline: .now() + (interval - elapsed) / .seconds(1), execute: item)
    }

    private func deliverChange() {
        lastChange = .now
        handler(.changed)
    }
}
