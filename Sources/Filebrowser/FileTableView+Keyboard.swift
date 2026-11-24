import AppKit

/// The key route of KTD20; U19 fills this in.
extension FileTableView {
    /// Delivers `event` at the window's input point; returns false to leave the key to the table itself.
    func routeKey(_ event: NSEvent) -> Bool { false }
}
