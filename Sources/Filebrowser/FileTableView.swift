import AppKit

/// The list: reports keys, clicks and right-clicks to its window controller; the model owns the selection (KTD4).
final class FileTableView: NSTableView {
    weak var controller: BrowserWindowController?

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(frame: .zero)
        allowsMultipleSelection = true
        allowsEmptySelection = true
        allowsTypeSelect = false
        allowsColumnReordering = false
        usesAlternatingRowBackgroundColors = true
        rowHeight = 22
        autosaveName = "FileTable"
        for column in [
            column("name", "Name", 360, sizeable: true),
            column("modified", "Date Modified", 130),
            column("size", "Size (KB)", 80, alignment: .right),
        ] { addTableColumn(column) }
        autosaveTableColumns = true
        setUpDragAndDrop()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func keyDown(with event: NSEvent) {
        if !routeKey(event) { super.keyDown(with: event) }
    }

    /// A right-click outside the selection selects that row first (AS19).
    override func menu(for event: NSEvent) -> NSMenu? {
        guard let controller else { return nil }
        let row = self.row(at: convert(event.locationInWindow, from: nil))
        if row >= 0, !selectedRowIndexes.contains(row) {
            selectRowIndexes([row], byExtendingSelection: false)
        }
        return ContextMenuBuilder.menu(for: row >= 0 ? controller.state.selection : [], in: controller)
    }

    private func column(_ id: String, _ title: String, _ width: CGFloat, sizeable: Bool = false,
                        alignment: NSTextAlignment = .left) -> NSTableColumn {
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id))
        column.title = title
        column.width = width
        column.minWidth = 50
        column.headerCell.alignment = alignment
        column.resizingMask = sizeable ? [.autoresizingMask, .userResizingMask] : .userResizingMask
        return column
    }
}

/// A row that can show the light mark of the Enter target while the focus is on the filter (AS25).
final class FileRowView: NSTableRowView {
    var isTarget = false {
        didSet { if isTarget != oldValue { needsDisplay = true } }
    }

    override func drawBackground(in dirtyRect: NSRect) {
        super.drawBackground(in: dirtyRect)
        guard isTarget, !isSelected else { return }
        NSColor.controlAccentColor.withAlphaComponent(0.15).setFill()
        bounds.insetBy(dx: 4, dy: 0).fill()
    }
}
