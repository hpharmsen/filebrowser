import Foundation
import Testing
@testable import FilebrowserCore

fileprivate typealias A = MenuModel.Action

/// The actions of a menu, in order.
private func actions(_ kind: FileItem.Kind?, _ path: String = "/Users/hp/x") -> [A] {
    MenuModel.entries(for: kind, at: URL(filePath: path), selectionCount: 1).map(\.action)
}

@Suite struct MenuModelTests {
    fileprivate let directory: [A] = [.newFolder, .newFile, .rename, .getInfo, .directorySize, .chmod,
                                      .createSymlink, .copyPath, .openInTerminal, .duplicate, .compress,
                                      .addToFavorites, .moveToTrash]
    fileprivate let file: [A] = [.openInPreview, .openWith, .rename, .getInfo, .chmod, .createSymlink, .copyPath,
                                 .duplicate, .compress, .moveToTrash]

    @Test func directoryGetsTheThirteenActionsOfR28() {
        #expect(directory.count == 13)
        #expect(actions(.directory) == directory)
    }

    @Test func backgroundDropsRenameDuplicateCompressAndTrash() {
        #expect(actions(nil) == directory.filter { ![.rename, .duplicate, .compress, .moveToTrash].contains($0) })
    }

    @Test func fileGetsTheTenActionsOfR30() {
        #expect(file.count == 10)
        #expect(actions(.file) == file)
    }

    @Test func packageGetsFileMenuPlusShowPackageContents() {
        var expected = file
        expected.insert(.showPackageContents, at: 2)
        #expect(actions(.package) == expected)
    }

    @Test func symlinksFollowTheirTarget() {
        #expect(actions(.symlinkToDirectory) == directory)
        #expect(actions(.symlinkToFile) == file)
        #expect(actions(.brokenSymlink) == file)
    }

    @Test func itemDirectlyInVolumesGetsEject() {
        #expect(actions(.directory, "/Volumes/Backup") == [.eject] + directory)
        #expect(!actions(.directory, "/Volumes/Backup/sub").contains(.eject))
        #expect(!actions(.directory, "/Users/hp/Volumes").contains(.eject))
        #expect(!actions(nil, "/Volumes/Backup").contains(.eject))
    }

    @Test func singleSelectionEnablesEverything() {
        let item = MenuModel.entries(for: .directory, at: URL(filePath: "/x"), selectionCount: 1)
        let background = MenuModel.entries(for: nil, at: URL(filePath: "/x"), selectionCount: 0)
        #expect(item.count == 13 && item.allSatisfy { $0.isEnabled })
        #expect(background.count == 9 && background.allSatisfy { $0.isEnabled })
    }

    @Test func twoSelectedEnablesOnlyCopyPathCompressChmodAndTrash() {
        let entries = MenuModel.entries(for: .directory, at: URL(filePath: "/x"), selectionCount: 2)
        #expect(entries.map(\.action) == directory)
        #expect(entries.filter(\.isEnabled).map(\.action) == [.chmod, .copyPath, .compress, .moveToTrash])
    }

    @Test func mainMenuFollowsTheSameRules() {
        #expect(MenuModel.isEnabled(.rename, count: 1))
        #expect(MenuModel.isEnabled(.duplicate, count: 1))
        #expect(!MenuModel.isEnabled(.rename, count: 2))
        #expect(!MenuModel.isEnabled(.duplicate, count: 2))
        #expect(MenuModel.isEnabled(.copyPath, count: 2))
        #expect(MenuModel.isEnabled(.moveToTrash, count: 3))
    }

    @Test func copyWorksOnTheWholeSelection() {
        #expect(MenuModel.isEnabled(.copy, count: 1))
        #expect(MenuModel.isEnabled(.copy, count: 5))
    }

    @Test func nothingIsEnabledWithoutTargets() {
        #expect(A.allCases.allSatisfy { !MenuModel.isEnabled($0, count: 0) })
    }
}
