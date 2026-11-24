import AppKit
import FilebrowserCore

/// Item commands on the command targets, as an extra responder-chain target (R28-R38, R50).
/// Context-menu items carry their targets as `[URL]`; main-menu items go through `BrowserState` (AS2).
final class ItemActions: NSObject, NSMenuItemValidation {
    private weak var controller: BrowserWindowController?

    init(controller: BrowserWindowController) {
        self.controller = controller
    }

    /// Runs a command that `BrowserState` resolved to `urls`.
    func perform(_ command: BrowserState.Command, on urls: [URL]) {
        switch command {
        case .duplicate: duplicate(urls)
        case .copyPath: copyPath(urls)
        case .trash: trash(urls)
        default: break
        }
    }

    /// Renames `url`; returns an error to show while the name cell stays open, or nil when done (AS18).
    func rename(_ url: URL, to name: String) -> String? {
        guard !name.isEmpty, name != url.lastPathComponent else { return nil }
        do {
            reveal(try FileOperations.rename(url, to: name))
            return nil
        } catch .alreadyExists {
            return "“\(name)” already exists."
        } catch {
            return Self.describe(error)
        }
    }

    /// The listed item at `url`, or read from disk for the shown directory.
    func item(_ url: URL) -> FileItem? {
        controller?.state.items.first { $0.url == url } ?? (try? FileItem(url: url))
    }

    // MARK: Main menu and context menu

    /// Item commands follow `MenuModel` and are off unless the list has the focus, so a text field keeps its keys (KTD20).
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard let action = item.action.flatMap({ Self.mainMenu[$0] }) else { return true }
        guard let controller, controller.window?.firstResponder is FileTableView else { return false }
        return MenuModel.isEnabled(action, count: controller.state.commandTargets.count)
    }

    @objc func rename(_ sender: Any?) { controller?.send(.command(.rename)) }

    @objc func duplicate(_ sender: Any?) { run(.duplicate, sender) }

    @objc func copyPath(_ sender: Any?) { run(.copyPath, sender) }

    @objc func moveToTrash(_ sender: Any?) { run(.trash, sender) }

    // MARK: Context menu only

    @objc func openInPreview(_ sender: Any?) {
        guard let preview = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Preview") else { return }
        open(targets(sender), with: preview)
    }

    @objc func openWithApp(_ sender: Any?) {
        let pair = targets(sender)
        if pair.count == 2 { open([pair[1]], with: pair[0]) }
    }

    @objc func showPackageContents(_ sender: Any?) {
        targets(sender).first.map { controller?.go(to: $0) }
    }

    @objc func eject(_ sender: Any?) {
        guard let url = targets(sender).first else { return }
        do { try NSWorkspace.shared.unmountAndEjectDevice(at: url) } catch {
            controller?.showMessage("Could not eject “\(url.lastPathComponent)”: \(error.localizedDescription)")
        }
    }

    @objc func newFolder(_ sender: Any?) { create("New folder", "untitled folder", sender, FileOperations.createDirectory) }

    @objc func newFile(_ sender: Any?) { create("New file", "untitled", sender, FileOperations.createFile) }

    @objc func getInfo(_ sender: Any?) {
        targets(sender).compactMap(item).forEach(InfoPanelController.show)
    }

    @objc func directorySize(_ sender: Any?) {
        targets(sender).first.map(SizePanel.show)
    }

    @objc func chmod(_ sender: Any?) {
        let urls = targets(sender)
        guard let window = controller?.window, !urls.isEmpty else { return }
        let subject = urls.count == 1 ? "“\(urls[0].lastPathComponent)”" : "\(urls.count) items"
        let mode = urls.count == 1 ? Self.mode(urls[0]) : ""
        InputSheets.ask("Permissions for \(subject), such as +x, u+x or 644:", initial: mode, in: window) { text in
            do throws(FileOperationError) { try FileOperations.setMode(text, on: urls) } catch { return Self.describe(error) }
            return nil
        }
    }

    @objc func createSymlink(_ sender: Any?) {
        guard let target = targets(sender).first, let window = controller?.window else { return }
        let path = Self.path(target)
        let name = (target.lastPathComponent as NSString).length
        InputSheets.ask("Create a symlink to “\(target.lastPathComponent)” at:", initial: path,
                        selecting: NSRange(location: (path as NSString).length - name, length: name), in: window) { [weak self] text in
            do throws(FileOperationError) { self?.reveal(try FileOperations.createSymlink(at: text, to: target)) } catch {
                return switch error {
                case .alreadyExists: "Something already exists at that path."
                case .notFound: "The enclosing folder does not exist."
                case .invalidName: "Enter an absolute path."
                default: Self.describe(error)
                }
            }
            return nil
        }
    }

    @objc func openInTerminal(_ sender: Any?) {
        guard let directory = targets(sender).first else { return }
        // `wezterm start` opens a window in the running GUI, or starts it.
        let process = Process()
        process.executableURL = URL(filePath: "/Applications/WezTerm.app/Contents/MacOS/wezterm")
        process.arguments = ["start", "--cwd", Self.path(directory)]
        do { try process.run() } catch { controller?.showMessage("WezTerm is not installed in /Applications.") }
    }

    @objc func compress(_ sender: Any?) {
        let urls = targets(sender)
        guard !urls.isEmpty else { return }
        Task { [weak self] in
            switch await Self.zip(urls) {
            case let .success(archive): self?.reveal(archive)
            case let .failure(error): self?.controller?.showMessage(Self.describe(error))
            }
        }
    }

    @objc func addToFavorites(_ sender: Any?) {
        targets(sender).first.map { controller?.settings.addFavorite($0) }
    }

    // MARK: Actions

    private func copyPath(_ urls: [URL]) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(urls.map(Self.path).joined(separator: "\n"), forType: .string)
    }

    /// A Finder-named copy next to each original, through the copy engine (R38).
    private func duplicate(_ urls: [URL]) {
        guard let directory = urls.first?.deletingLastPathComponent() else { return }
        Task { [weak self] in
            let summary = await CopyEngine().run(urls, into: directory, request: .copy) { _ in .init(.keepBoth) }
            if let problem = summary.problems.first {
                let reason = if case let .failed(error) = problem.reason { Self.describe(error) } else { "\(problem.reason)" }
                self?.controller?.showMessage("Could not duplicate “\(problem.source.lastPathComponent)”: \(reason)")
            }
            summary.placed.first.map { self?.reveal($0) }
        }
    }

    /// Asks once when a directory is among the items (R31, AS17).
    private func trash(_ urls: [URL]) {
        guard let window = controller?.window, !urls.isEmpty else { return }
        guard urls.contains(where: { item($0)?.kind == .directory }) else { return trashNow(urls) }
        let subject = urls.count == 1 ? "“\(urls[0].lastPathComponent)”" : "\(urls.count) items"
        InputSheets.confirm("Move \(subject) to the Trash?", button: "Move to Trash", in: window) { [weak self] in
            self?.trashNow(urls)
        }
    }

    /// Only a volume without a trash leads to the offer to delete for good (AS17).
    private func trashNow(_ urls: [URL]) {
        var noTrash: [URL] = [], failure: String?
        for url in urls {
            do { _ = try FileOperations.trash(url) } catch .noTrash { noTrash.append(url) } catch {
                failure = failure ?? Self.describe(error)
            }
        }
        if let failure { controller?.showMessage(failure) }
        guard let window = controller?.window, let first = noTrash.first else { return }
        let volume = (try? first.resourceValues(forKeys: [.volumeNameKey]))?.volumeName ?? "this volume"
        let subject = noTrash.count == 1 ? "“\(first.lastPathComponent)”" : "\(noTrash.count) items"
        InputSheets.confirm("Delete \(subject) permanently?", info: "The volume “\(volume)” has no Trash. This cannot be undone.",
                            button: "Delete", in: window) { [weak self] in
            for url in noTrash {
                do throws(FileOperationError) { try FileOperations.deletePermanently(url) } catch { self?.controller?.showMessage(Self.describe(error)) }
            }
        }
    }

    /// New folder and New file: in the clicked directory, or in the shown one on the empty area (AS4).
    private func create(_ title: String, _ initial: String, _ sender: Any?,
                        _ make: @escaping (String, URL) throws(FileOperationError) -> URL) {
        guard let directory = targets(sender).first, let window = controller?.window else { return }
        InputSheets.ask("\(title) in “\(directory.lastPathComponent)”:", initial: initial, in: window) { [weak self] name in
            do throws(FileOperationError) { self?.reveal(try make(name, directory)) } catch {
                return error == .alreadyExists ? "“\(name)” already exists." : Self.describe(error)
            }
            return nil
        }
    }

    // MARK: Helpers

    /// Context-menu items carry their targets; the main menu acts through `BrowserState`.
    private func targets(_ sender: Any?) -> [URL] {
        (sender as? NSMenuItem)?.representedObject as? [URL] ?? controller?.state.commandTargets ?? []
    }

    private func run(_ command: BrowserState.Command, _ sender: Any?) {
        if let urls = (sender as? NSMenuItem)?.representedObject as? [URL] {
            perform(command, on: urls)
        } else {
            controller?.send(.command(command))
        }
    }

    private func open(_ urls: [URL], with app: URL) {
        NSWorkspace.shared.open(urls, withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration()) { [weak self] _, error in
            guard let error else { return }
            Task { @MainActor in self?.controller?.showMessage(error.localizedDescription) }
        }
    }

    /// Relists the shown directory and selects `url` when it lives there, even if sorting moves it.
    private func reveal(_ url: URL) {
        guard let controller, let directory = controller.state.directory,
              Self.path(url.deletingLastPathComponent()) == Self.path(directory) else { return }
        controller.go(to: directory, select: url)
    }

    @concurrent private static func zip(_ urls: [URL]) async -> Result<URL, FileOperationError> {
        do { return .success(try FileOperations.compress(urls)) } catch { return .failure(error) }
    }

    /// The full path without a trailing slash.
    private nonisolated static func path(_ url: URL) -> String {
        let path = url.standardizedFileURL.path(percentEncoded: false)
        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }

    /// The current permissions in octal, such as `644`.
    private static func mode(_ url: URL) -> String {
        let mode = (try? FileManager.default.attributesOfItem(atPath: path(url)))?[.posixPermissions] as? Int
        return mode.map { String($0 & 0o7777, radix: 8) } ?? ""
    }

    /// A message with the reason (U14: an action without write permission says why).
    private static func describe(_ error: FileOperationError) -> String {
        switch error {
        case .alreadyExists: "An item with that name already exists."
        case .invalidName: "That name is not allowed."
        case .invalidMode: "Invalid permissions; use for example +x, u+x or 644."
        case .noTrash: "This volume has no Trash."
        case .notFound: "The item no longer exists."
        case let .permissionDenied(path): "No permission for “\(URL(filePath: path).lastPathComponent)”."
        case let .underlying(text): text
        }
    }

    private static let mainMenu: [Selector: MenuModel.Action] = [
        #selector(rename(_:) as (ItemActions) -> (Any?) -> Void): .rename,
        #selector(duplicate(_:) as (ItemActions) -> (Any?) -> Void): .duplicate,
        #selector(copyPath(_:) as (ItemActions) -> (Any?) -> Void): .copyPath,
        #selector(moveToTrash(_:)): .moveToTrash,
    ]
}

/// Get directory size: a running count, then the total; closing the panel stops the count (R34).
private final class SizePanel: NSObject, NSWindowDelegate {
    private static var open: Set<SizePanel> = []
    private let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 320, height: 90),
                                styleMask: [.titled, .closable, .utilityWindow], backing: .buffered, defer: false)
    private let label = NSTextField(labelWithString: "Counting…")
    private let button = NSButton(title: "Cancel", target: nil, action: nil)
    private var task: Task<Void, Never>?

    static func show(_ url: URL) {
        let size = SizePanel(url)
        open.insert(size)
        size.panel.center()
        size.panel.makeKeyAndOrderFront(nil)
    }

    private init(_ url: URL) {
        super.init()
        panel.title = url.lastPathComponent
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        button.target = panel
        button.action = #selector(NSWindow.performClose(_:))
        let stack = NSStackView(views: [label, button])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
        panel.contentView = stack
        task = Task { [weak self] in
            let total = try? await DirectorySizer.size(of: url) { size in
                Task { @MainActor in self?.show(size, done: false) }
            }
            if let total { self?.show(total, done: true) }
        }
    }

    private func show(_ size: DirectorySize, done: Bool) {
        guard task?.isCancelled == false else { return }
        let bytes = ByteCountFormatter.string(fromByteCount: size.bytes, countStyle: .file)
        label.stringValue = "\(size.files.formatted()) files, \(bytes)" + (done ? "" : "…")
            + (size.skipped ? " (some folders could not be read)" : "")
        if done { button.title = "Close" }
    }

    func windowWillClose(_ notification: Notification) {
        task?.cancel()
        Self.open.remove(self)
    }
}
