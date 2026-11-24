import AppKit
import FilebrowserCore

/// Drag source and drop target of the list (R40-R42): rows leave as file URLs, drops land on a directory row
/// or, anywhere else, in the shown directory.
extension FileTableView {
    /// Registers the dragged types the list accepts.
    func setUpDragAndDrop() {
        registerForDraggedTypes([.fileURL])
        // Link lets a folder dropped between the favorites become a favorite (R27).
        setDraggingSourceOperationMask([.copy, .move, .link, .generic], forLocal: true)
        setDraggingSourceOperationMask([.copy, .move, .link, .generic], forLocal: false)
    }

    /// The pasteboard item for dragging `row`.
    func dragWriter(forRow row: Int) -> (any NSPasteboardWriting)? {
        item(at: row)?.url as NSURL?
    }

    /// The operation a drop at `row` would perform; a drop beside a directory row targets the whole list.
    func validateFileDrop(_ info: any NSDraggingInfo, row: Int, operation: NSTableView.DropOperation) -> NSDragOperation {
        guard let (destination, onRow) = dropDestination(row: row, operation: operation),
              let result = controller?.transferActions.dragOperation(info, into: destination), !result.isEmpty else { return [] }
        if !onRow { setDropRow(-1, dropOperation: .on) }
        return result
    }

    /// Performs a drop at `row`.
    func acceptFileDrop(_ info: any NSDraggingInfo, row: Int, operation: NSTableView.DropOperation) -> Bool {
        guard let (destination, _) = dropDestination(row: row, operation: operation) else { return false }
        return controller?.transferActions.drop(info, into: destination) ?? false
    }

    /// The directory under the pointer, or the shown directory; `onRow` tells which.
    private func dropDestination(row: Int, operation: NSTableView.DropOperation) -> (URL, onRow: Bool)? {
        if operation == .on, let item = item(at: row), item.kind == .directory || item.kind == .symlinkToDirectory {
            return (item.url, true)
        }
        return controller?.state.directory.map { ($0, false) }
    }

    /// The row as the table shows it, which may lag the state while a name cell is open (AS12).
    private func item(at row: Int) -> FileItem? {
        (0..<numberOfRows).contains(row) ? controller?.item(row) : nil
    }
}
