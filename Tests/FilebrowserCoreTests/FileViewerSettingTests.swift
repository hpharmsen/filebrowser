import Foundation
import Testing
@testable import FilebrowserCore

/// A throwaway preferences domain, so the tests never touch the real global `NSFileViewer`.
final class TestDomain {
    let name = "fbtest-\(UUID().uuidString)"

    var value: String? {
        get { CFPreferencesCopyValue(FileViewerSetting.key as CFString, name as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? String }
        set {
            CFPreferencesSetValue(FileViewerSetting.key as CFString, newValue as CFString?, name as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
            CFPreferencesSynchronize(name as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        }
    }

    deinit { value = nil }
}

@Suite final class FileViewerSettingTests {
    let domain = TestDomain()
    var setting: FileViewerSetting { FileViewerSetting(bundleID: "nl.harmsen.filebrowser", domain: domain.name) }

    @Test func offWithoutKey() {
        #expect(!setting.isEnabled)
    }

    @Test func turningOnWritesOwnBundleID() {
        #expect(setting.setEnabled(true))
        #expect(domain.value == "nl.harmsen.filebrowser")
        #expect(setting.isEnabled)
    }

    @Test func turningOffRemovesKeyAndNeverWritesFinder() {
        #expect(setting.setEnabled(true))
        #expect(setting.setEnabled(false))
        #expect(domain.value == nil)
        #expect(!setting.isEnabled)
    }

    @Test func otherViewerIsOffAndLeftAlone() {
        domain.value = "com.cocoatech.PathFinder"
        #expect(!setting.isEnabled)
        #expect(setting.setEnabled(false))
        #expect(domain.value == "com.cocoatech.PathFinder")
    }

    @Test func emptyValueIsOff() {
        domain.value = ""
        #expect(!setting.isEnabled)
    }
}
