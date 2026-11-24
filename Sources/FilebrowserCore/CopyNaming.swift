import Foundation

/// The first free name for a duplicate, a kept copy or an archive, the way Finder names them (R38).
public enum CopyNaming {
    /// Finder's duplicate name: `a copy.txt`, then `a copy 2.txt`.
    public static func duplicate(_ name: String, isTaken: (String) -> Bool) -> String { name }

    /// Finder's Keep Both name: `a.txt` if free, else `a 2.txt`, `a 3.txt`.
    public static func keepBoth(_ name: String, isTaken: (String) -> Bool) -> String { name }

    /// Finder's Compress name: `a.txt.zip` for one item, `Archive.zip` for several, then ` 2`.
    public static func archive(_ names: [String], isTaken: (String) -> Bool) -> String { "" }
}
