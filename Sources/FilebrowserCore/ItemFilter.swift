import Foundation

/// Decides which items of a listing are visible for a filter text (R8, R10, AS9).
public enum ItemFilter {
    /// Indices of the visible items, in their original order.
    public static func visibleIndices(in items: [FileItem], filter: String) -> [Int] {
        let needle = FileItem.searchName(for: filter)
        let candidates = needle.hasPrefix(".") ? Array(items.indices) : items.indices.filter { !items[$0].isHidden }
        guard !needle.isEmpty else { return candidates }
        let starts = candidates.filter { items[$0].searchName.hasPrefix(needle) }
        guard starts.isEmpty else { return starts }
        let bytes = Array(needle.utf8)
        return candidates.filter { contains(items[$0].searchName, bytes) }
    }

    /// Byte search: both sides are already folded and composed, and String.contains is 10x too slow.
    private static func contains(_ name: String, _ needle: [UInt8]) -> Bool {
        var name = name
        return name.withUTF8 { memmem($0.baseAddress, $0.count, needle, needle.count) != nil }
    }
}
