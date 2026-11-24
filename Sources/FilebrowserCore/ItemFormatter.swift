import Foundation

/// Display text per column (R7, AS8, AS11).
public struct ItemFormatter: Sendable {
    private let dateStyle: Date.VerbatimFormatStyle
    private let kbStyle = IntegerFormatStyle<Int>(locale: Locale(identifier: "nl_NL"))

    public init(timeZone: TimeZone = .current) {
        dateStyle = Date.VerbatimFormatStyle(
            format: "\(day: .twoDigits)-\(month: .twoDigits)-\(year: .defaultDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
            timeZone: timeZone, calendar: Calendar(identifier: .gregorian))
    }

    /// Name with `/` for directories and `@` for symlinks.
    public func name(_ item: FileItem) -> String {
        switch item.kind {
        case .directory: item.name + "/"
        case .symlinkToDirectory, .symlinkToFile, .brokenSymlink: item.name + "@"
        case .file, .package: item.name
        }
    }

    /// Modification date as `dd-MM-yyyy HH:mm`.
    public func date(_ item: FileItem) -> String { item.modified.formatted(dateStyle) }

    /// Size in KB rounded up, empty for directory-like items and packages.
    public func size(_ item: FileItem) -> String {
        item.kind.isDirectoryLike || item.kind == .package ? "" : ((item.size + 1023) / 1024).formatted(kbStyle)
    }
}
