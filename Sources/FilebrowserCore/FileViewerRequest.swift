import Foundation

/// One window a request asks for: a directory and at most one name to select.
public struct ViewerWindow: Equatable, Sendable {
    public let directory: URL
    public var select: String?
}

/// Turns the URLs of `application(_:open:)` into windows; open, `fb` and Show in Finder look the same (KTD3, KTD4).
public enum FileViewerRequest {
    /// What a path is: gone, a directory that opens itself, or an item selected in its directory.
    public enum Kind: Sendable { case missing, directory, item }

    public static func windows(for urls: [URL], kind: (URL) -> Kind) -> [ViewerWindow] {
        []
    }
}
