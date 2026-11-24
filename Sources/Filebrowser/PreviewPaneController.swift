import AppKit
import FilebrowserCore
import Quartz
import SwiftUI

/// The preview pane right of the list and the window's Quick Look role (R23, R24, KTD11).
final class PreviewPaneController: NSViewController {
    private weak var controller: BrowserWindowController?
    private let preview: QLPreviewView = QLPreviewView(frame: .zero, style: .normal)
    private let metadata = NSHostingView(rootView: MetadataView())
    private var target: FileItem?
    private var previewURL: URL?
    private var debounce: Task<Void, Never>?
    private var keyMonitor: Any?
    private var quickLookURLs: [URL] = []
    private var quickLookActive = false

    init(controller: BrowserWindowController) {
        self.controller = controller
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let view = NSView()
        preview.shouldCloseWithWindow = false
        preview.isHidden = true
        metadata.sizingOptions = [.intrinsicContentSize]
        for subview in [preview, metadata] as [NSView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            view.widthAnchor.constraint(greaterThanOrEqualToConstant: 200),
            preview.topAnchor.constraint(equalTo: view.topAnchor),
            preview.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            preview.bottomAnchor.constraint(equalTo: metadata.topAnchor),
            metadata.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            metadata.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            metadata.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        self.view = view
        // A click in the preview may take the first responder; the next key without Cmd goes back to the list.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.reclaimFocus(event) }
            return event
        }
    }

    /// Shows the preview target, or nothing, after 100 ms without a new target (KTD11).
    func show(_ item: FileItem?) {
        guard item != target else { return }
        target = item
        debounce?.cancel()
        debounce = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(100))
            if !Task.isCancelled { self?.apply(item) }
        }
    }

    private func apply(_ item: FileItem?) {
        let url = item?.kind == .brokenSymlink ? nil : item?.url
        if url != previewURL {
            previewURL = url
            preview.previewItem = url as NSURL?
            preview.isHidden = url == nil
        }
        metadata.rootView = MetadataView(rows: item.map(MetadataView.rows) ?? [])
        // With Quick Look open, the panel follows the selection.
        if quickLookActive, let url {
            quickLookURLs = [url]
            QLPreviewPanel.shared()?.reloadData()
        }
    }

    private func reclaimFocus(_ event: NSEvent) {
        guard !event.modifierFlags.contains(.command), let window = view.window, event.window === window,
              let responder = window.firstResponder as? NSView, responder.isDescendant(of: view) else { return }
        controller?.focusList()
    }

    // MARK: Quick Look

    /// Opens Quick Look on `urls`, or closes it when it is open (AE13).
    func quickLook(_ urls: [URL]) {
        guard let panel = QLPreviewPanel.shared() else { return }
        if panel.isVisible {
            panel.orderOut(nil)
            return
        }
        quickLookURLs = urls
        panel.orderFront(nil)
    }

    var acceptsQuickLook: Bool { true }

    func beginQuickLook(_ panel: QLPreviewPanel) {
        quickLookActive = true
        panel.dataSource = self
        panel.delegate = self
        panel.reloadData()
    }

    func endQuickLook(_ panel: QLPreviewPanel) {
        quickLookActive = false
        panel.dataSource = nil
        panel.delegate = nil
    }

    /// Releases the preview when the window closes.
    func close() {
        debounce?.cancel()
        keyMonitor.map(NSEvent.removeMonitor)
        keyMonitor = nil
        preview.close()
    }
}

extension PreviewPaneController: @preconcurrency QLPreviewPanelDataSource, @preconcurrency QLPreviewPanelDelegate {
    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { quickLookURLs.count }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        quickLookURLs[index] as NSURL
    }

    /// Keys in the panel go to the list, so arrows change the item and space closes the panel.
    func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard event.type == .keyDown, let window = view.window else { return false }
        window.makeKey()
        controller?.focusList()
        window.firstResponder?.keyDown(with: event)
        return true
    }
}
