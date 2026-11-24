import AppKit
import FilebrowserCore

/// Item commands on the command targets, as an extra responder-chain target (R28-R38); U14 fills this in.
final class ItemActions: NSObject {
    private weak var controller: BrowserWindowController?

    init(controller: BrowserWindowController) {
        self.controller = controller
    }

    /// Runs a command that `BrowserState` resolved to `urls`.
    func perform(_ command: BrowserState.Command, on urls: [URL]) {}

    /// Renames `url`; returns an error to show while the name cell stays open, or nil when done (AS18).
    func rename(_ url: URL, to name: String) -> String? { nil }
}
