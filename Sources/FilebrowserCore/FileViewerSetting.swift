import Foundation

/// The global `NSFileViewer` default that sends Show in Finder to this app (KTD1).
public struct FileViewerSetting: Sendable {
    public static let key = "NSFileViewer"
    private let bundleID: String
    private let domain: String

    /// `domain` is a preferences application ID; nil means all apps, like `defaults write -g`.
    public init(bundleID: String, domain: String? = nil) {
        self.bundleID = bundleID
        self.domain = domain ?? (kCFPreferencesAnyApplication as String)
    }

    public var isEnabled: Bool { false }

    /// Writes or removes the key; false when macOS did not save it. Turning off leaves another app's value alone.
    public func setEnabled(_ on: Bool) -> Bool { false }
}
