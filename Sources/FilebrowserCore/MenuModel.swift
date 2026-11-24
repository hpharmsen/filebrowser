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
    public static func entries(for kind: FileItem.Kind?, at url: URL, selectionCount: Int) -> [Entry] {
        let actions: [Action] = switch kind {
        case nil: directoryActions.filter { !itemOnly.contains($0) }
        case .directory, .symlinkToDirectory: directoryActions
        case .package: Array(fileActions.prefix(2)) + [.showPackageContents] + fileActions.dropFirst(2)
        case .file, .symlinkToFile, .brokenSymlink: fileActions
        }
        // R50: only an item directly in /Volumes; the shown directory has no row to eject.
        let eject = kind != nil && url.deletingLastPathComponent().standardizedFileURL.path == "/Volumes"
        // The empty area always acts on the one shown directory.
        let count = kind == nil ? 1 : selectionCount
        return ((eject ? [.eject] : []) + actions).map { Entry($0, isEnabled($0, count: count)) }
    }

    /// Whether `action` applies to `count` command targets; also drives the main menu.
    public static func isEnabled(_ action: Action, count: Int) -> Bool {
        count == 1 || (count > 1 && multiple.contains(action))
    }

    private static let directoryActions: [Action] = [
        .newFolder, .newFile, .rename, .getInfo, .directorySize, .chmod, .createSymlink, .copyPath,
        .openInTerminal, .duplicate, .compress, .addToFavorites, .moveToTrash,
    ]
    private static let fileActions: [Action] = [
        .openInPreview, .openWith, .rename, .getInfo, .chmod, .createSymlink, .copyPath, .duplicate, .compress,
        .moveToTrash,
    ]
    /// Missing on the empty area (R29).
    private static let itemOnly: Set<Action> = [.rename, .duplicate, .compress, .moveToTrash]
    /// Enabled for a multiple selection (AS19); copy works on the whole selection (R45).
    private static let multiple: Set<Action> = [.chmod, .copyPath, .compress, .moveToTrash, .copy]
}
