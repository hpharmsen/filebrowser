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

    /// One window per directory in order of first appearance; it selects the first item asked for there (AS2).
    public static func windows(for urls: [URL], kind: (URL) -> Kind) -> [ViewerWindow] {
        var result: [ViewerWindow] = []
        for url in urls {
            let k = kind(url)
            guard k != .missing else { continue }
            let target = url.standardizedFileURL
            let window = k == .directory
                ? ViewerWindow(directory: target, select: nil)
                : ViewerWindow(directory: target.deletingLastPathComponent(), select: target.lastPathComponent)
            if let i = result.firstIndex(where: { $0.directory.path == window.directory.path }) {
                result[i].select = result[i].select ?? window.select
            } else {
                result.append(window)
            }
        }
        return result
    }
}

extension FileViewerRequest.Kind {
    /// Reads what is at `url`; a symlink to a directory counts as a directory, a package as an item.
    public init(of url: URL) {
        // Resolve first: isDirectoryKey does not follow a final symlink (AS8 of plan 001).
        guard let values = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        else { self = .missing; return }
        self = values.isDirectory == true && values.isPackage != true ? .directory : .item
    }
}
