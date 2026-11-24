import AppKit
import FilebrowserCore

/// Builds the right-click menu (R28-R30, R50) from `MenuModel`; the items run on `ItemActions`.
enum ContextMenuBuilder {
    /// The menu for the clicked items, or for the shown directory when `urls` is empty.
    static func menu(for urls: [URL], in controller: BrowserWindowController) -> NSMenu? {
        guard let directory = controller.state.directory else { return nil }
        let targets = urls.isEmpty ? [directory] : urls
        let kind = urls.first.flatMap { controller.itemActions.item($0)?.kind }
        guard urls.isEmpty || kind != nil else { return nil }
        let menu = NSMenu()
        menu.autoenablesItems = false
        for entry in MenuModel.entries(for: kind, at: targets[0], selectionCount: urls.count) {
            if separatedBefore.contains(entry.action), menu.numberOfItems > 0 { menu.addItem(.separator()) }
            let item = menu.addItem(withTitle: title(entry.action, targets[0]), action: selectors[entry.action],
                                    keyEquivalent: "")
            item.target = controller.itemActions
            item.representedObject = targets
            item.isEnabled = entry.isEnabled
            if let (key, modifiers) = shortcuts[entry.action] {
                item.keyEquivalent = key
                item.keyEquivalentModifierMask = modifiers
            }
            if entry.action == .openWith { item.submenu = openWithMenu(targets[0], controller.itemActions) }
        }
        return menu
    }

    /// The apps that can open `url`, the default one first.
    private static func openWithMenu(_ url: URL, _ actions: ItemActions) -> NSMenu {
        let workspace = NSWorkspace.shared
        let preferred = workspace.urlForApplication(toOpen: url)
        let apps = (preferred.map { [$0] } ?? []) + workspace.urlsForApplications(toOpen: url).filter { $0 != preferred }
        let menu = NSMenu()
        for app in apps {
            let name = FileManager.default.displayName(atPath: app.path(percentEncoded: false))
            let item = menu.addItem(withTitle: name.hasSuffix(".app") ? String(name.dropLast(4)) : name,
                                    action: #selector(ItemActions.openWithApp(_:)), keyEquivalent: "")
            item.target = actions
            item.representedObject = [app, url]
            item.image = workspace.icon(forFile: app.path(percentEncoded: false))
            item.image?.size = NSSize(width: 16, height: 16)
        }
        if apps.isEmpty { menu.addItem(withTitle: "No Applications", action: nil, keyEquivalent: "").isEnabled = false }
        return menu
    }

    private static func title(_ action: MenuModel.Action, _ url: URL) -> String {
        action == .eject ? "Eject “\(url.lastPathComponent)”" : titles[action] ?? ""
    }

    /// Groups as in Finder.
    private static let separatedBefore: Set<MenuModel.Action> = [
        .newFolder, .rename, .getInfo, .copyPath, .duplicate, .addToFavorites, .moveToTrash,
    ]

    private static let titles: [MenuModel.Action: String] = [
        .openInPreview: "Open in Preview", .openWith: "Open With", .showPackageContents: "Show Package Contents",
        .newFolder: "New Folder…", .newFile: "New File…", .rename: "Rename", .getInfo: "Get Info",
        .directorySize: "Get Directory Size", .chmod: "Chmod…", .createSymlink: "Create Symlink…",
        .copyPath: "Copy Path", .openInTerminal: "Open in Terminal", .duplicate: "Duplicate", .compress: "Compress",
        .addToFavorites: "Add to Favorites", .moveToTrash: "Move to Trash",
    ]

    private static let selectors: [MenuModel.Action: Selector] = [
        .openInPreview: #selector(ItemActions.openInPreview(_:)),
        .showPackageContents: #selector(ItemActions.showPackageContents(_:)),
        .eject: #selector(ItemActions.eject(_:)),
        .newFolder: #selector(ItemActions.newFolder(_:)),
        .newFile: #selector(ItemActions.newFile(_:)),
        .rename: #selector(ItemActions.rename(_:)),
        .getInfo: #selector(ItemActions.getInfo(_:)),
        .directorySize: #selector(ItemActions.directorySize(_:)),
        .chmod: #selector(ItemActions.chmod(_:)),
        .createSymlink: #selector(ItemActions.createSymlink(_:)),
        .copyPath: #selector(ItemActions.copyPath(_:)),
        .openInTerminal: #selector(ItemActions.openInTerminal(_:)),
        .duplicate: #selector(ItemActions.duplicate(_:)),
        .compress: #selector(ItemActions.compress(_:)),
        .addToFavorites: #selector(ItemActions.addToFavorites(_:)),
        .moveToTrash: #selector(ItemActions.moveToTrash(_:)),
    ]

    /// Shown only; the main menu owns the key equivalents.
    private static let shortcuts: [MenuModel.Action: (String, NSEvent.ModifierFlags)] = [
        .rename: (String(UnicodeScalar(NSF2FunctionKey)!), []),
        .duplicate: ("d", .command),
        .copyPath: ("c", [.command, .option]),
        .moveToTrash: ("\u{8}", .command),
    ]
}
