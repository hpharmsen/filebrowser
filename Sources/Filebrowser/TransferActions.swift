import AppKit

/// Copy, paste and move via the pasteboard, as an extra responder-chain target (R39); U15 fills this in.
final class TransferActions: NSObject {
    private weak var controller: BrowserWindowController?
    private let operations: OperationCenter

    init(controller: BrowserWindowController, operations: OperationCenter) {
        self.controller = controller
        self.operations = operations
    }

    /// Puts `urls` on the pasteboard.
    func copy(_ urls: [URL]) {}
}
