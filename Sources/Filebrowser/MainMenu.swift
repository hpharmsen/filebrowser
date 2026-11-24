import AppKit

/// Selectors of the app's own menu commands; whoever implements one in the responder chain enables its item.
@objc protocol MenuActions {
    @objc optional func newWindow(_ sender: Any?)
    @objc optional func showSettings(_ sender: Any?)
    @objc optional func goBack(_ sender: Any?)
    @objc optional func goForward(_ sender: Any?)
    @objc optional func editPath(_ sender: Any?)
    @objc optional func rename(_ sender: Any?)
    @objc optional func duplicate(_ sender: Any?)
    @objc optional func copyPath(_ sender: Any?)
    @objc optional func moveToTrash(_ sender: Any?)
    @objc optional func moveHere(_ sender: Any?)
}

/// The whole main menu, built in code because there is no nib (KTD20).
enum MainMenu {
    static func make() -> NSMenu {
        let windowMenu = menu("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:))),
            .separator(),
            item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:))),
        ])
        NSApp.windowsMenu = windowMenu
        let main = NSMenu()
        for submenu in [appMenu(), fileMenu(), editMenu(), goMenu(), windowMenu] {
            let root = NSMenuItem(title: submenu.title, action: nil, keyEquivalent: "")
            root.submenu = submenu
            main.addItem(root)
        }
        return main
    }

    private static func appMenu() -> NSMenu {
        menu("Filebrowser", [
            item("About Filebrowser", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            .separator(),
            item("Settings…", #selector(MenuActions.showSettings(_:)), ","),
            .separator(),
            item("Hide Filebrowser", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("Quit Filebrowser", #selector(NSApplication.terminate(_:)), "q"),
        ])
    }

    private static func fileMenu() -> NSMenu {
        menu("File", [
            item("New Window", #selector(MenuActions.newWindow(_:)), "n"),
            .separator(),
            item("Rename", #selector(MenuActions.rename(_:)), String(UnicodeScalar(NSF2FunctionKey)!), []),
            item("Duplicate", #selector(MenuActions.duplicate(_:)), "d"),
            item("Copy Path", #selector(MenuActions.copyPath(_:)), "c", [.command, .option]),
            item("Move to Trash", #selector(MenuActions.moveToTrash(_:)), "\u{8}"),
            .separator(),
            item("Close Window", #selector(NSWindow.performClose(_:)), "w"),
        ])
    }

    private static func editMenu() -> NSMenu {
        menu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Move Item Here", #selector(MenuActions.moveHere(_:)), "v", [.command, .option]),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])
    }

    private static func goMenu() -> NSMenu {
        menu("Go", [
            item("Back", #selector(MenuActions.goBack(_:)), "["),
            item("Forward", #selector(MenuActions.goForward(_:)), "]"),
            .separator(),
            item("Go to Path…", #selector(MenuActions.editPath(_:)), "l"),
        ])
    }

    private static func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        return menu
    }

    private static func item(_ title: String, _ action: Selector, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }
}
