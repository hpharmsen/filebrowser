import AppKit
import FilebrowserCore
import Synchronization

/// Runs copy and move operations for the whole app, independent of windows (KTD9).
/// It never holds a window: windows see the result through their watcher.
final class OperationCenter {
    private let panel = OperationPanelController()
    private var running: [Transfer] = []

    /// Whether an operation is still running.
    var isRunning: Bool { !running.isEmpty }

    /// Transfers `sources` into `destination`; the panel appears after one second, or at once for a question (AS16).
    /// `placed` gets the items that arrived, also after a cancel.
    func start(_ sources: [URL], into destination: URL, request: TransferPlanner.Request,
               placed: @escaping ([URL]) -> Void = { _ in }) {
        guard !sources.isEmpty else { return }
        let operation = Transfer(title: Self.title(sources, destination, request))
        let box = operation.progress
        let engine = CopyEngine(progress: { progress in box.set(progress) })
        running.append(operation)
        panel.add(operation)
        operation.task = Task { [weak self, panel] in
            let summary = await engine.run(sources, into: destination, request: request) { conflict in
                await panel.ask(conflict, for: operation)
            }
            self?.finish(operation, summary)
            placed(summary.placed)
        }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            if self?.running.contains(where: { $0 === operation }) == true { self?.panel.show() }
        }
    }

    /// Cancels every operation and returns once each has cleaned up its temporary item (AS16).
    func cancelAll() async {
        let operations = running
        operations.forEach(panel.cancel)
        for operation in operations { await operation.task?.value }
    }

    private func finish(_ operation: Transfer, _ summary: CopyEngine.Summary) {
        running.removeAll { $0 === operation }
        panel.remove(operation)
        // A skip is the user's own choice, not a failure (AS15).
        let failed = summary.problems.filter { $0.reason != .skipped }
        if !failed.isEmpty { panel.report(failed, title: operation.title) }
    }

    /// "Copying “a.txt” to “Docs”", or "Moving 3 items to “Docs”".
    private static func title(_ sources: [URL], _ destination: URL, _ request: TransferPlanner.Request) -> String {
        let moves = switch request {
        case .copy: false
        case .move: true
        case .drag: TransferPlanner().plan(sources, into: destination, request: request)
            .contains { $0.decision == .move || $0.decision == .moveAcrossVolumes }
        }
        let subject = sources.count == 1 ? "“\(sources[0].lastPathComponent)”" : "\(sources.count) items"
        return "\(moves ? "Moving" : "Copying") \(subject) to “\(destination.lastPathComponent)”"
    }
}

/// One running transfer as the panel shows it.
final class Transfer {
    let title: String
    let progress = ProgressBox()
    var task: Task<Void, Never>?

    init(title: String) {
        self.title = title
    }
}

/// The latest progress, written by the engine off the main actor and read by the panel's timer.
nonisolated final class ProgressBox: Sendable {
    private let value = Mutex<CopyEngine.Progress?>(nil)

    func set(_ progress: CopyEngine.Progress) { value.withLock { $0 = progress } }
    /// Nil until the engine has counted the items.
    func get() -> CopyEngine.Progress? { value.withLock { $0 } }
}
