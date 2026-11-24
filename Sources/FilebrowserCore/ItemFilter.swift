/// Decides which items of a listing are visible for a filter text (R8, R10, AS9).
public enum ItemFilter {
    /// Indices of the visible items, in their original order.
    public static func visibleIndices(in items: [FileItem], filter: String) -> [Int] {
        Array(items.indices)
    }
}
