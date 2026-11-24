import Foundation

/// Expands `~` and Tab-completes a typed path (R3, R4).
public struct PathCompleter: Sendable {
    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    /// The typed text with a leading `~` replaced by the home directory.
    public func expand(_ text: String) -> String {
        guard text == "~" || text.hasPrefix("~/") else { return text }
        let path = home.path(percentEncoded: false)
        return (path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path) + text.dropFirst()
    }

    /// The typed text with its last component completed, in the user's own spelling.
    public func complete(_ text: String) -> String {
        if text == "~" { return "~/" }
        guard let slash = text.lastIndex(of: "/"), expand(text).hasPrefix("/") else { return text }
        let head = String(text[...slash]), typed = String(text[text.index(after: slash)...])
        let parent = expand(head)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: parent) else { return text }
        let matches = names.filter { name in
            (typed.hasPrefix(".") || !name.hasPrefix("."))
                && (typed.isEmpty || name.range(of: typed, options: [.caseInsensitive, .anchored]) != nil)
        }
        guard let first = matches.first else { return text }
        if matches.count == 1 {
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: parent + first, isDirectory: &isDir)
            return head + first + (isDir.boolValue ? "/" : "")
        }
        let shared = matches.dropFirst().reduce(Substring(first)) { prefix, name in
            prefix.prefix(zip(prefix, name).prefix { String($0).caseInsensitiveCompare(String($1)) == .orderedSame }.count)
        }
        return shared.count > typed.count ? head + shared : text
    }
}
