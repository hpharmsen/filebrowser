import AppKit
import FilebrowserCore
import SwiftUI

/// Get info: the data block plus owner, permissions, full path and symlink target in a floating panel, one per item (KTD11).
final class InfoPanelController: NSWindowController, NSWindowDelegate {
    private static var open: [URL: InfoPanelController] = [:]
    private let url: URL

    /// Shows the panel for `item`, or brings its existing panel to the front.
    static func show(_ item: FileItem) {
        let controller = open[item.url] ?? InfoPanelController(item)
        open[item.url] = controller
        controller.showWindow(nil)
    }

    private init(_ item: FileItem) {
        url = item.url
        let base = MetadataView.rows(item)
        let host = NSHostingView(rootView: InfoContent(rows: base))
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 460, height: 260),
                            styleMask: [.titled, .closable, .utilityWindow], backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.isReleasedWhenClosed = false
        panel.title = "\(item.name) Info"
        panel.contentView = host
        super.init(window: panel)
        panel.delegate = self
        panel.center()
        Task {
            host.rootView = InfoContent(rows: base + (await Self.extraRows(item.url)))
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func windowWillClose(_ notification: Notification) { Self.open[url] = nil }

    /// Reads owner, permissions and symlink target off the main actor; the link itself, not its target.
    @concurrent private static func extraRows(_ url: URL) async -> [MetadataRow] {
        let path = url.path(percentEncoded: false)
        let attributes = (try? FileManager.default.attributesOfItem(atPath: path)) ?? [:]
        var rows = [
            MetadataRow(label: "Owner", value: attributes[.ownerAccountName] as? String ?? "--"),
            MetadataRow(label: "Permissions", value: (attributes[.posixPermissions] as? Int).map(permissions) ?? "--"),
            MetadataRow(label: "Path", value: path),
        ]
        if let target = try? FileManager.default.destinationOfSymbolicLink(atPath: path) {
            rows.append(MetadataRow(label: "Target", value: target))
        }
        return rows
    }

    /// `rwxr-xr-x (755)`.
    private nonisolated static func permissions(_ mode: Int) -> String {
        let letters = (0..<9).map { bit in mode & (1 << (8 - bit)) != 0 ? Array("rwx")[bit % 3] : "-" }
        return String(letters) + " (" + String(mode & 0o777, radix: 8) + ")"
    }
}

/// The data block at a fixed width and its full height, so the panel grows with the rows (long paths wrap).
private struct InfoContent: View {
    let rows: [MetadataRow]

    var body: some View {
        MetadataView(rows: rows).frame(width: 460).fixedSize(horizontal: false, vertical: true)
    }
}
