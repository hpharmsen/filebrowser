import AppKit
import FilebrowserCore

/// The key route of KTD20: every key without Cmd goes through AppKit's text input and reaches `BrowserState`
/// as text (composed characters such as `é` as one) or as a key from the Keyboard contract.
extension FileTableView: NSTextInputClient {
    /// Delivers `event` at the window's input point; returns false to leave the key to the table itself.
    func routeKey(_ event: NSEvent) -> Bool {
        guard !event.modifierFlags.contains(.command) else { return false }
        let route = keyRoute
        route.repeated = event.isARepeat
        route.toTable = false
        interpretKeyEvents([event])
        guard route.toTable else { return true }
        // NSTableView handles arrows and paging in its own keyDown, which calls back into doCommand(by:).
        route.passing = true
        defer { route.passing = false }
        super.keyDown(with: event)
        return true
    }

    /// The standard selectors from `MainMenu` reach the command input; a text field handles them itself (KTD20).
    @objc func copy(_ sender: Any?) { controller?.send(.command(.copy)) }

    override func selectAll(_ sender: Any?) { controller?.send(.command(.selectAll)) }

    /// Copy follows `MenuModel` like the other item commands (KTD20); the rest keeps NSTableView's own validation.
    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        guard item.action == #selector(copy(_:)) else { return super.validateUserInterfaceItem(item) }
        return MenuModel.isEnabled(.copy, count: controller?.state.commandTargets.count ?? 0)
    }

    // MARK: NSTextInputClient

    func insertText(_ string: Any, replacementRange: NSRange) {
        let route = keyRoute
        route.marked = NSAttributedString()
        let text = (string as? NSAttributedString)?.string ?? string as? String ?? ""
        guard !route.passing, !text.isEmpty, !text.unicodeScalars.contains(where: Self.isControl) else { return }
        controller?.send(.key(.text(text), repeated: route.repeated))
    }

    /// Contract keys go to `BrowserState`; other commands go to the table in List and are dropped silently otherwise.
    override func doCommand(by selector: Selector) {
        let route = keyRoute
        if route.passing { return super.doCommand(by: selector) }
        if let key = Self.contractKeys[selector] {
            controller?.send(.key(key, repeated: route.repeated))
        } else {
            route.toTable = controller?.state.focus == .list
        }
    }

    /// The composition in progress, such as `´` after Option+E, lives in the view (KTD20).
    func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) {
        keyRoute.marked = string as? NSAttributedString ?? NSAttributedString(string: string as? String ?? "")
    }

    func unmarkText() { keyRoute.marked = NSAttributedString() }

    func hasMarkedText() -> Bool { keyRoute.marked.length > 0 }

    func markedRange() -> NSRange {
        hasMarkedText() ? NSRange(location: 0, length: keyRoute.marked.length) : NSRange(location: NSNotFound, length: 0)
    }

    func selectedRange() -> NSRange { NSRange(location: keyRoute.marked.length, length: 0) }

    func attributedSubstring(forProposedRange range: NSRange, actualRange: NSRangePointer?) -> NSAttributedString? { nil }

    func validAttributesForMarkedText() -> [NSAttributedString.Key] { [] }

    /// Candidate windows of input methods appear below the top row.
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer?) -> NSRect {
        let row = numberOfRows > 0 ? rect(ofRow: 0) : bounds
        return window?.convertToScreen(convert(row, to: nil)) ?? .zero
    }

    func characterIndex(for point: NSPoint) -> Int { NSNotFound }

    // MARK: State

    private static let contractKeys: [Selector: BrowserState.Key] = [
        #selector(NSResponder.moveUp(_:)): .up,
        #selector(NSResponder.moveDown(_:)): .down,
        #selector(NSResponder.insertNewline(_:)): .enter,
        #selector(NSResponder.deleteBackward(_:)): .backspace,
        #selector(NSResponder.cancelOperation(_:)): .escape,
        #selector(NSResponder.insertTab(_:)): .tab,
        #selector(NSResponder.insertBacktab(_:)): .tab,
    ]

    /// Control characters and the private-use characters of function keys are no text.
    private static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value < 0x20 || scalar.value == 0x7F || (0xF700...0xF8FF).contains(scalar.value)
    }

    /// An extension cannot hold stored properties, so the route's state hangs on the table as an associated object.
    private var keyRoute: KeyRoute {
        if let route = objc_getAssociatedObject(self, &KeyRoute.handle) as? KeyRoute { return route }
        let route = KeyRoute()
        objc_setAssociatedObject(self, &KeyRoute.handle, route, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return route
    }
}

private final class KeyRoute {
    static var handle = 0
    var marked = NSAttributedString()
    /// The repeat flag of the key being interpreted; a repeated key does not navigate (AS28).
    var repeated = false
    /// Set when the key is a command outside the contract that the table handles itself in List.
    var toTable = false
    /// True while the table's own keyDown runs, so its callbacks take AppKit's default route.
    var passing = false
}
