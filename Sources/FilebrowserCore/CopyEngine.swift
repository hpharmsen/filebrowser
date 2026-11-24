import Darwin
import Foundation

/// Copies, moves and duplicates items with `copyfile(3)`, always via a temporary name (KTD8, R38, R43, R44).
public struct CopyEngine: Sendable {
    /// The answer options of the conflict question (AS15).
    public enum Choice: Equatable, Sendable { case stop, skip, replace, keepBoth }

    /// A choice, optionally for all remaining conflicts.
    public struct Answer: Equatable, Sendable {
        public let choice: Choice
        public let forAll: Bool

        public init(_ choice: Choice, forAll: Bool = false) {
            self.choice = choice
            self.forAll = forAll
        }
    }

    /// An existing item in the way of a source.
    public struct Conflict: Equatable, Sendable {
        public let source: URL
        public let existing: URL
        /// The volume has no trash: Replace removes the original for good.
        public let replaceIsPermanent: Bool
        /// Items still to come after this one, for showing "for all".
        public let remaining: Int
    }

    /// Progress over the whole operation.
    public struct Progress: Equatable, Sendable {
        public var completedBytes: Int64 = 0, totalBytes: Int64 = 0
        public var completedFiles = 0, totalFiles = 0

        /// Done as a fraction from 0 to 1.
        public var fraction: Double { totalBytes > 0 ? Double(completedBytes) / Double(totalBytes) : (totalFiles > 0 ? Double(completedFiles) / Double(totalFiles) : 1) }
    }

    /// Why an item did not arrive.
    public enum Reason: Equatable, Sendable {
        case skipped, refused, cannotReplace, unsupported
        case failed(FileOperationError)
    }

    /// One item in the closing overview.
    public struct Problem: Equatable, Sendable {
        public let source: URL
        public let reason: Reason
    }

    /// The outcome of an operation.
    public struct Summary: Sendable {
        public var placed: [URL] = []
        public var problems: [Problem] = []
        public var cancelled = false
    }

    /// Asks the user what to do about a conflict.
    public typealias Resolver = @Sendable (Conflict) async -> Answer

    let clone: Bool
    let planner: TransferPlanner
    let trasher: FileOperations.Trasher
    let hasTrash: @Sendable (URL) -> Bool
    let progress: @Sendable (Progress) -> Void

    public init(
        clone: Bool = true,
        planner: TransferPlanner = TransferPlanner(),
        trasher: @escaping FileOperations.Trasher = FileOperations.systemTrash,
        hasTrash: @escaping @Sendable (URL) -> Bool = CopyEngine.systemHasTrash,
        progress: @escaping @Sendable (Progress) -> Void = { _ in }
    ) {
        self.clone = clone
        self.planner = planner
        self.trasher = trasher
        self.hasTrash = hasTrash
        self.progress = progress
    }

    /// Whether the volume of `url` has a trash (creating its trash directory if needed, as trashing would).
    public static let systemHasTrash: @Sendable (URL) -> Bool = { url in
        (try? FileManager.default.url(for: .trashDirectory, in: .userDomainMask, appropriateFor: url, create: true)) != nil
    }

    /// Transfers the sources into `destination`; cancel by cancelling the calling task.
    @concurrent public func run(_ sources: [URL], into destination: URL, request: TransferPlanner.Request, resolve: @escaping Resolver) async -> Summary {
        var job = Job(engine: self, destination: destination, resolve: resolve)
        await job.run(planner.plan(sources, into: destination, request: request))
        return job.summary
    }
}

/// One item of a source tree as it was before copying.
private struct Entry {
    let path: String, relative: String, type: mode_t, size: off_t, modified: timespec

    init?(_ path: String, _ relative: String) {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        (self.path, self.relative, type, size, modified) = (path, relative, info.st_mode & S_IFMT, info.st_size, info.st_mtimespec)
    }

    /// A FIFO, socket or device, which is never copied (AS27).
    var isSpecial: Bool { type != S_IFREG && type != S_IFDIR && type != S_IFLNK }
    var countsAsFile: Bool { type == S_IFREG || type == S_IFLNK }
    var bytes: Int64 { type == S_IFREG ? Int64(size) : 0 }

    /// The tree under `root`, the root first; nil when the root is gone. Symlinked directories are not entered.
    static func tree(_ root: URL) -> [Entry]? {
        let base = root.path
        guard let top = Entry(base, "") else { return nil }
        guard top.type == S_IFDIR else { return [top] }
        let paths = FileManager.default.enumerator(atPath: base)?.allObjects as? [String] ?? []
        return [top] + paths.compactMap { Entry(base + "/" + $0, $0) }
    }

    /// Whether the source file is unchanged and its copy under `copy` is complete.
    func arrived(in copy: String) -> Bool {
        guard !isSpecial else { return true }
        // A directory may gain entries during the copy; those stay behind, so only files must be unchanged.
        guard let now = Entry(path, relative), type == S_IFDIR || (now.size == size && now.modified.tv_sec == modified.tv_sec
              && now.modified.tv_nsec == modified.tv_nsec),
              let copied = Entry(relative.isEmpty ? copy : copy + "/" + relative, relative)
        else { return false }
        return copied.type == type && (type != S_IFREG || copied.size == size)
    }
}

/// The state that the `copyfile` callback updates while one item is copied.
private final class CopyContext {
    var progress: CopyEngine.Progress
    let report: (CopyEngine.Progress) -> Void
    var error: (code: Int32, path: String)?
    var skipped: [URL] = []
    var cancelled = false
    private var fileStart: Int64 = 0, fileSize: Int64 = 0

    init(progress: CopyEngine.Progress, report: @escaping (CopyEngine.Progress) -> Void) {
        self.progress = progress
        self.report = report
    }

    /// Handles one callback: records errors and skips, checks cancelling, reports progress.
    func handle(_ what: Int32, _ stage: Int32, _ state: copyfile_state_t?, _ source: UnsafePointer<CChar>?) -> Int32 {
        let code = errno
        let path = source.map { String(cString: $0) } ?? ""
        if Task.isCancelled {
            cancelled = true
            return COPYFILE_QUIT
        }
        // copyfile returns 0 even after a failure it passed to us, so the error is kept here.
        if what == COPYFILE_RECURSE_ERROR || stage == COPYFILE_ERR {
            error = (code, path)
            return COPYFILE_QUIT
        }
        switch (what, stage) {
        case (COPYFILE_RECURSE_FILE, COPYFILE_START):
            guard let entry = Entry(path, ""), !entry.isSpecial else {
                skipped.append(URL(filePath: path))
                return COPYFILE_SKIP
            }
            (fileStart, fileSize) = (progress.completedBytes, entry.bytes)
        case (COPYFILE_RECURSE_FILE, COPYFILE_FINISH):
            // A cloned file reports no bytes, so progress moves per finished file as well.
            progress.completedFiles += 1
            progress.completedBytes = fileStart + fileSize
            report(progress)
        case (COPYFILE_COPY_DATA, COPYFILE_PROGRESS):
            var copied: off_t = 0
            copyfile_state_get(state, UInt32(COPYFILE_STATE_COPIED), &copied)
            progress.completedBytes = fileStart + min(Int64(copied), fileSize)
            report(progress)
        default: break
        }
        return COPYFILE_CONTINUE
    }
}

/// One run of the engine: the conflict memory, the progress and the summary.
private struct Job {
    /// How a finished item gets its final name.
    enum Placement { case exact, replace, keepBoth, duplicate }

    let engine: CopyEngine, destination: URL, resolve: CopyEngine.Resolver
    var summary = CopyEngine.Summary()
    var progress = CopyEngine.Progress()
    var remembered: CopyEngine.Choice?

    mutating func run(_ steps: [TransferPlanner.Step]) async {
        let trees = steps.map { Entry.tree($0.source) }
        for entry in trees.compactMap(\.self).joined() where entry.countsAsFile {
            progress.totalFiles += 1
            progress.totalBytes += entry.bytes
        }
        for (index, step) in steps.enumerated() {
            if Task.isCancelled { summary.cancelled = true }
            if summary.cancelled { return }
            let start = progress
            await transfer(step, tree: trees[index], remaining: steps.count - index - 1)
            guard !summary.cancelled else { return }
            let files = trees[index]?.filter(\.countsAsFile) ?? []
            progress.completedFiles = max(progress.completedFiles, start.completedFiles + files.count)
            progress.completedBytes = max(progress.completedBytes, start.completedBytes + files.reduce(0) { $0 + $1.bytes })
            report(progress)
        }
        progress.completedFiles = progress.totalFiles
        progress.completedBytes = progress.totalBytes
        report(progress)
    }

    /// Reports progress, never past the total.
    func report(_ progress: CopyEngine.Progress) {
        var progress = progress
        progress.completedBytes = min(progress.completedBytes, progress.totalBytes)
        progress.completedFiles = min(progress.completedFiles, progress.totalFiles)
        engine.progress(progress)
    }

    mutating func problem(_ source: URL, _ reason: CopyEngine.Reason) {
        summary.problems.append(CopyEngine.Problem(source: source, reason: reason))
    }

    /// Copies or moves one item: ask on conflict, copy to a temporary name, then place it exclusively (KTD8).
    mutating func transfer(_ step: TransferPlanner.Step, tree: [Entry]?, remaining: Int) async {
        let source = step.source
        switch step.decision {
        case .skip: return
        case .refuse: return problem(source, .refused)
        default: break
        }
        guard let tree else { return problem(source, .failed(.notFound)) }
        guard !tree[0].isSpecial else { return problem(source, .unsupported) }
        let target = destination.appending(path: source.lastPathComponent)
        var placement = step.decision == .duplicate ? Placement.duplicate : .exact
        if placement == .exact, FileOperations.exists(target.path) {
            guard let chosen = await ask(source, target, remaining) else { return }
            placement = chosen
        }
        let isTemporary = step.decision != .move
        var item = source
        if isTemporary {
            item = destination.appending(path: ".filebrowser-\(UUID().uuidString)")
            guard copy(source, to: item, tree: tree, verify: step.decision == .moveAcrossVolumes) else { return discard(item) }
        }
        // Only a temporary item is ever discarded; a moved source stays where it is.
        while true {
            if isTemporary, Task.isCancelled {
                discard(item)
                summary.cancelled = true
                return
            }
            do throws(FileOperationError) {
                summary.placed.append(try place(item, as: placement, target: target))
                break
            } catch .alreadyExists {
                guard let chosen = await ask(source, target, remaining) else { return isTemporary ? discard(item) : () }
                placement = chosen
            } catch {
                if isTemporary { discard(item) }
                return problem(source, .failed(error))
            }
        }
        if step.decision == .moveAcrossVolumes { removeSource(tree) }
    }

    /// The placement for a conflict, or nil when the item is done (skipped, stopped or refused).
    mutating func ask(_ source: URL, _ target: URL, _ remaining: Int) async -> Placement? {
        let existing = onDisk(target)
        let choice: CopyEngine.Choice
        if let remembered {
            choice = remembered
        } else {
            let conflict = CopyEngine.Conflict(source: source, existing: existing, replaceIsPermanent: !engine.hasTrash(destination), remaining: remaining)
            let answer = await resolve(conflict)
            if answer.forAll { remembered = answer.choice }
            choice = answer.choice
        }
        switch choice {
        case .stop: summary.cancelled = true
        case .skip: problem(source, .skipped)
        case .keepBoth: return .keepBoth
        case .replace:
            guard !engine.planner.contains(existing, source) else { problem(source, .cannotReplace); return nil }
            return .replace
        }
        return nil
    }

    /// Copies `source` to the temporary `temp`; on failure records the problem or the cancel and returns false.
    mutating func copy(_ source: URL, to temp: URL, tree: [Entry], verify: Bool) -> Bool {
        let job = self
        let context = CopyContext(progress: progress) { job.report($0) }
        let callback: copyfile_callback_t = { what, stage, state, source, _, context in
            Unmanaged<CopyContext>.fromOpaque(context!).takeUnretainedValue().handle(what, stage, state, source)
        }
        let state = copyfile_state_alloc()
        defer { copyfile_state_free(state) }
        copyfile_state_set(state, UInt32(COPYFILE_STATE_STATUS_CB), unsafeBitCast(callback, to: UnsafeRawPointer.self))
        copyfile_state_set(state, UInt32(COPYFILE_STATE_STATUS_CTX), Unmanaged.passUnretained(context).toOpaque())
        var flags = copyfile_flags_t(COPYFILE_ALL | COPYFILE_RECURSIVE | COPYFILE_NOFOLLOW)
        if engine.clone { flags |= copyfile_flags_t(COPYFILE_CLONE) }
        let result = withExtendedLifetime(context) { copyfile(source.path, temp.path, state, flags) }
        let code = errno
        progress = context.progress
        summary.problems += context.skipped.map { CopyEngine.Problem(source: $0, reason: .unsupported) }
        if context.cancelled || Task.isCancelled {
            summary.cancelled = true
        } else if let error = context.error {
            problem(source, .failed(FileOperations.fail(error.code, error.path)))
        } else if result != 0 {
            problem(source, .failed(FileOperations.fail(code, source.path)))
        } else if verify, !tree.allSatisfy({ $0.arrived(in: temp.path) }) {
            // A move across volumes removes the source, so everything must have arrived unchanged (KTD8).
            problem(source, .failed(.underlying("\(source.path) changed during the move")))
        } else {
            return true
        }
        return false
    }

    /// Gives `item` its final name without ever overwriting anything that was not chosen for Replace.
    func place(_ item: URL, as placement: Placement, target: URL) throws(FileOperationError) -> URL {
        switch placement {
        case .exact:
            try rename(item, target)
            return target
        case .replace:
            let existing = onDisk(target)
            if engine.hasTrash(destination) {
                _ = try FileOperations.trash(existing, using: engine.trasher)
                try rename(item, target)
                return target
            }
            // No trash: swap atomically, then the original, now under the item's name, goes for good.
            guard renamex_np(item.path, existing.path, UInt32(RENAME_SWAP)) == 0 else { throw FileOperations.fail(errno, existing.path) }
            try? FileOperations.deletePermanently(item)
            return existing
        case .keepBoth, .duplicate:
            let name = target.lastPathComponent
            let taken: (String) -> Bool = { FileOperations.exists(destination.appending(path: $0).path) }
            while true {
                let free = placement == .keepBoth ? CopyNaming.keepBoth(name, isTaken: taken) : CopyNaming.duplicate(name, isTaken: taken)
                let url = destination.appending(path: free)
                do throws(FileOperationError) {
                    try rename(item, url)
                    return url
                } catch .alreadyExists { continue }
            }
        }
    }

    /// `url` with the name as stored on disk, which on a case-insensitive volume may differ in case.
    func onDisk(_ url: URL) -> URL {
        url.deletingLastPathComponent().appending(path: (try? url.resourceValues(forKeys: [.nameKey]).name) ?? url.lastPathComponent)
    }

    /// Renames without overwriting.
    func rename(_ from: URL, _ to: URL) throws(FileOperationError) {
        guard renamex_np(from.path, to.path, UInt32(RENAME_EXCL)) == 0 else { throw FileOperations.fail(errno, to.path) }
    }

    /// Removes a temporary item of this run.
    func discard(_ temp: URL) {
        try? FileManager.default.removeItem(at: temp)
    }

    /// Removes the source of a verified move item by item, directories only when empty, deepest first.
    func removeSource(_ tree: [Entry]) {
        for entry in tree.reversed() where !entry.isSpecial {
            _ = entry.type == S_IFDIR ? rmdir(entry.path) : unlink(entry.path)
        }
    }
}
