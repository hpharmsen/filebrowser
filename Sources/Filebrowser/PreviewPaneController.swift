import AppKit
import FilebrowserCore
import Quartz

/// The preview pane right of the list and the window's Quick Look role (R23, R24); U12 fills this in.
final class PreviewPaneController: NSViewController {
    private weak var controller: BrowserWindowController?

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() { view = NSView() }

    /// Shows the preview target, or nothing.
    func show(_ item: FileItem?) {}

    /// Opens Quick Look on `urls`.
    func quickLook(_ urls: [URL]) {}

    var acceptsQuickLook: Bool { false }
    func beginQuickLook(_ panel: QLPreviewPanel) {}
    func endQuickLook(_ panel: QLPreviewPanel) {}

    /// Releases the preview when the window closes.
    func close() {}
}
