import AppKit

/// Drag source and drop target of the list; U15 fills this in.
extension FileTableView {
    /// Registers the dragged types the list accepts.
    func setUpDragAndDrop() {}

    /// The pasteboard item for dragging `row`.
    func dragWriter(forRow row: Int) -> (any NSPasteboardWriting)? { nil }

    /// The operation a drop at `row` would perform.
    func validateFileDrop(_ info: any NSDraggingInfo, row: Int, operation: NSTableView.DropOperation) -> NSDragOperation { [] }

    /// Performs a drop at `row`.
    func acceptFileDrop(_ info: any NSDraggingInfo, row: Int, operation: NSTableView.DropOperation) -> Bool { false }
}
