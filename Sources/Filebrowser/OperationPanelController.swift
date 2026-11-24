import AppKit
import FilebrowserCore

/// The panel of `OperationCenter`: a row per operation with progress and a cancel button, the conflict question
/// and the closing overview of failed items, one sheet at a time (KTD9, AS15).
final class OperationPanelController: NSObject {
    private let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 440, height: 60),
                                styleMask: [.titled, .closable, .utilityWindow], backing: .buffered, defer: false)
    private let stack = NSStackView()
    private var rows: [(operation: Transfer, view: OperationRow)] = []
    /// Questions and overviews; the first one is on screen.
    private var sheets: [Sheet] = []
    private var timer: Timer?
    private var placed = false

    private struct Sheet {
        let alert: NSAlert
        let operation: Transfer?
        let done: (NSApplication.ModalResponse) -> Void
    }

    override init() {
        super.init()
        panel.title = "Operations"
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
        panel.contentView = stack
    }

    func add(_ operation: Transfer) {
        let view = OperationRow(title: operation.title) { [weak self] in self?.cancel(operation) }
        rows.append((operation, view))
        stack.addArrangedSubview(view)
        view.widthAnchor.constraint(equalToConstant: 408).isActive = true
        fit()
        timer = timer ?? Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func remove(_ operation: Transfer) {
        rows.first { $0.operation === operation }?.view.removeFromSuperview()
        rows.removeAll { $0.operation === operation }
        fit()
        hideIfIdle()
    }

    func show() {
        if !placed {
            panel.center()
            placed = true
        }
        panel.orderFront(nil)
    }

    /// Cancels `operation`; a question of it that is open or waiting answers Stop.
    func cancel(_ operation: Transfer) {
        operation.task?.cancel()
        let waiting = sheets.dropFirst().filter { $0.operation === operation }
        sheets = sheets.prefix(1) + sheets.dropFirst().filter { $0.operation !== operation }
        waiting.forEach { $0.done(.stop) }
        if let first = sheets.first, first.operation === operation { panel.endSheet(first.alert.window, returnCode: .stop) }
    }

    /// The conflict question of AS15 on the panel; "Apply to all" only when more items follow.
    func ask(_ conflict: CopyEngine.Conflict, for operation: Transfer) async -> CopyEngine.Answer {
        guard operation.task?.isCancelled != true else { return .init(.stop) }
        let alert = NSAlert()
        alert.messageText = "“\(conflict.existing.lastPathComponent)” already exists in “\(conflict.existing.deletingLastPathComponent().lastPathComponent)”."
        alert.informativeText = conflict.replaceIsPermanent
            ? "This volume has no Trash: Replace deletes the existing item permanently."
            : "Replace moves the existing item to the Trash."
        for title in ["Replace", "Keep Both", "Skip", "Stop"] { alert.addButton(withTitle: title) }
        alert.buttons[3].keyEquivalent = "\u{1b}"
        if conflict.remaining > 0 {
            alert.showsSuppressionButton = true
            alert.suppressionButton?.title = "Apply to all"
        }
        return await withCheckedContinuation { continuation in
            present(Sheet(alert: alert, operation: operation) { response in
                let choice: CopyEngine.Choice = switch response {
                case .alertFirstButtonReturn: .replace
                case .alertSecondButtonReturn: .keepBoth
                case .alertThirdButtonReturn: .skip
                default: .stop
                }
                continuation.resume(returning: .init(choice, forAll: alert.suppressionButton?.state == .on))
            })
        }
    }

    /// One overview of the items that did not arrive (AS15).
    func report(_ problems: [CopyEngine.Problem], title: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "\(title): \(problems.count == 1 ? "1 item" : "\(problems.count) items") did not arrive."
        let lines = problems.prefix(20).map { "\($0.source.lastPathComponent): \(Self.describe($0.reason))" }
        alert.informativeText = (lines + (problems.count > 20 ? ["…and \(problems.count - 20) more"] : [])).joined(separator: "\n")
        present(Sheet(alert: alert, operation: nil) { _ in })
    }

    private func present(_ sheet: Sheet) {
        sheets.append(sheet)
        if sheets.count == 1 { presentNext() }
    }

    private func presentNext() {
        guard let sheet = sheets.first else { return hideIfIdle() }
        show()
        panel.makeKeyAndOrderFront(nil)
        sheet.alert.beginSheetModal(for: panel) { [weak self] response in
            self?.sheets.removeFirst()
            sheet.done(response)
            self?.presentNext()
        }
    }

    private func hideIfIdle() {
        guard rows.isEmpty, sheets.isEmpty else { return }
        timer?.invalidate()
        timer = nil
        panel.orderOut(nil)
    }

    private func fit() {
        panel.setContentSize(NSSize(width: 440, height: max(60, stack.fittingSize.height)))
    }

    private func tick() {
        for (operation, view) in rows { operation.progress.get().map(view.show) }
    }

    private static func describe(_ reason: CopyEngine.Reason) -> String {
        switch reason {
        case .skipped: "skipped"
        case .refused: "cannot go into itself or one of its own folders"
        case .cannotReplace: "cannot replace a folder that contains it"
        case .unsupported: "special files are not copied"
        case .failed(.notFound): "the item no longer exists"
        case .failed(.permissionDenied(let path)): "no permission for “\(URL(filePath: path).lastPathComponent)”"
        case .failed(.underlying(let text)): text
        case .failed(let error): "\(error)"
        }
    }
}

/// Title, progress bar, file count and a cancel button for one operation.
private final class OperationRow: NSStackView {
    private let bar = NSProgressIndicator()
    private let detail = NSTextField(labelWithString: "Preparing…")
    private let onCancel: () -> Void

    init(title: String, onCancel: @escaping () -> Void) {
        self.onCancel = onCancel
        super.init(frame: .zero)
        let label = NSTextField(labelWithString: title)
        label.lineBreakMode = .byTruncatingMiddle
        bar.isIndeterminate = false
        bar.minValue = 0
        bar.maxValue = 1
        detail.textColor = .secondaryLabelColor
        detail.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelClicked))
        cancel.controlSize = .small
        let line = NSStackView(views: [bar, cancel])
        line.orientation = .horizontal
        orientation = .vertical
        alignment = .leading
        spacing = 4
        [label, line, detail].forEach(addArrangedSubview)
        line.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
        label.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ progress: CopyEngine.Progress) {
        bar.doubleValue = progress.fraction
        guard progress.totalFiles > 0 else { return }
        let bytes = ByteCountFormatter.string(fromByteCount: progress.completedBytes, countStyle: .file)
        let total = ByteCountFormatter.string(fromByteCount: progress.totalBytes, countStyle: .file)
        detail.stringValue = "\(progress.completedFiles) of \(progress.totalFiles) files, \(bytes) of \(total)"
    }

    @objc private func cancelClicked() { onCancel() }
}
