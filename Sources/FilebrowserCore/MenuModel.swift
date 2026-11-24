import Foundation

/// Which item actions a menu shows and which are enabled (R28-R30, R50, AS19, KTD20).
public enum MenuModel {
    public enum Action: Sendable, Hashable, CaseIterable {
        case openInPreview, openWith, showPackageContents, eject, newFolder, newFile, rename, getInfo,
             directorySize, chmod, createSymlink, copyPath, openInTerminal, duplicate, compress,
             addToFavorites, moveToTrash, copy
    }

    public struct Entry: Sendable, Hashable {
        public let action: Action
        public let isEnabled: Bool

        public init(_ action: Action, _ isEnabled: Bool) {
            self.action = action
            self.isEnabled = isEnabled
        }
    }

    /// The right-click menu for the clicked item at `url`, or for the shown directory when `kind` is nil.
    public static func entries(for kind: FileItem.Kind?, at url: URL, selectionCount: Int) -> [Entry] { [] }

    /// Whether `action` applies to `count` command targets; also drives the main menu.
    public static func isEnabled(_ action: Action, count: Int) -> Bool { false }
}
