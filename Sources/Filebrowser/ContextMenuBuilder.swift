import AppKit

/// Builds the right-click menu (R28-R30); U14 fills this in.
enum ContextMenuBuilder {
    /// The menu for the clicked items, or for the shown directory when `urls` is empty.
    static func menu(for urls: [URL], in controller: BrowserWindowController) -> NSMenu? { nil }
}
