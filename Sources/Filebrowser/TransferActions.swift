import AppKit
import FilebrowserCore

/// Copy, paste and move via the pasteboard, as an extra responder-chain target (R39, KTD10),
/// and the drop logic shared by the list, the path bar and the favorites bar (R40-R42).
final class TransferActions: NSObject, NSMenuItemValidation {
    private weak var controller: BrowserWindowController?
    private let operations: OperationCenter

    init(controller: BrowserWindowController, operations: OperationCenter) {
        self.controller = controller
        self.operations = operations
    }

    /// Puts `urls` on the pasteboard as file URLs; the pasting side decides between copy and move (KTD10).
    func copy(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects(urls as [NSURL])
    }

    /// Cmd+V copies the pasteboard items into the shown directory; text on the pasteboard does nothing.
    @objc func paste(_ sender: Any?) { transferPasteboard(.copy) }

    /// Cmd+Option+V moves them instead (R39).
    @objc func moveHere(_ sender: Any?) { transferPasteboard(.move) }

    /// Both need file URLs on the pasteboard and the list as first responder, so a text field keeps its keys (KTD20).
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard let controller, controller.window?.firstResponder is FileTableView,
              controller.state.focus != .loading else { return false }
        return !Self.fileURLs(NSPasteboard.general).isEmpty
    }

    // MARK: Dropping

    /// What a drop of `info` into `destination` would do; empty when nothing would happen, so the target stays dark.
    func dragOperation(_ info: any NSDraggingInfo, into destination: URL) -> NSDragOperation {
        let decisions = TransferPlanner().plan(Self.fileURLs(info.draggingPasteboard), into: destination,
                                               request: Self.dragRequest).map(\.decision)
        if decisions.contains(where: { $0 == .move || $0 == .moveAcrossVolumes }) { return .move }
        return decisions.contains { $0 == .copy || $0 == .duplicate } ? .copy : []
    }

    /// Starts the transfer for a drop into `destination`.
    func drop(_ info: any NSDraggingInfo, into destination: URL) -> Bool {
        guard !dragOperation(info, into: destination).isEmpty else { return false }
        operations.start(Self.fileURLs(info.draggingPasteboard), into: destination, request: Self.dragRequest)
        return true
    }

    /// The file URLs on `pasteboard`; empty for text or a file promise.
    static func fileURLs(_ pasteboard: NSPasteboard) -> [URL] {
        pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }

    /// Option held while dragging always copies (R42).
    private static var dragRequest: TransferPlanner.Request { .drag(option: NSEvent.modifierFlags.contains(.option)) }

    private func transferPasteboard(_ request: TransferPlanner.Request) {
        guard let directory = controller?.state.directory else { return }
        operations.start(Self.fileURLs(NSPasteboard.general), into: directory, request: request)
    }
}

extension NSView {
    /// The light-up of a drop target while something is dragged over it.
    func showDropHighlight(_ on: Bool) {
        wantsLayer = true
        layer?.cornerRadius = 4
        layer?.backgroundColor = on ? NSColor.controlAccentColor.withAlphaComponent(0.25).cgColor : nil
    }
}
