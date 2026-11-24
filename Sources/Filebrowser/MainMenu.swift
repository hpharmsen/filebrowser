import AppKit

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
            item("Settings…", #selector(AppDelegate.showSettings(_:)), ","),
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
            item("New Window", #selector(AppDelegate.newWindow(_:)), "n"),
            .separator(),
            item("Rename", #selector(ItemActions.rename(_:) as (ItemActions) -> (Any?) -> Void), String(UnicodeScalar(NSF2FunctionKey)!), []),
            item("Duplicate", #selector(ItemActions.duplicate(_:) as (ItemActions) -> (Any?) -> Void), "d"),
            item("Copy Path", #selector(ItemActions.copyPath(_:) as (ItemActions) -> (Any?) -> Void), "c", [.command, .option]),
            item("Move to Trash", #selector(ItemActions.moveToTrash(_:)), "\u{8}"),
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
            item("Move Item Here", #selector(TransferActions.moveHere(_:)), "v", [.command, .option]),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])
    }

    private static func goMenu() -> NSMenu {
        menu("Go", [
            item("Back", #selector(BrowserWindowController.goBack(_:)), "["),
            item("Forward", #selector(BrowserWindowController.goForward(_:)), "]"),
            .separator(),
            item("Go to Path…", #selector(BrowserWindowController.editPath(_:)), "l"),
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
