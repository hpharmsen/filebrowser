import AppKit

/// The favorites bar above the list (R26); U13 fills this in.
final class FavoritesBarView: NSView {
    static let height: CGFloat = 28
    private weak var controller: BrowserWindowController?

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(frame: .zero)
        heightAnchor.constraint(equalToConstant: Self.height).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Shows `favorites` in display order; called on start and on every change.
    func show(_ favorites: [URL]) {}
}
