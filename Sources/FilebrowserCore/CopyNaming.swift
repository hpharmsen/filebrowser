import Foundation

/// The first free name for a duplicate, a kept copy or an archive, the way Finder names them (R38).
public enum CopyNaming {
    /// Finder's duplicate name: `a copy.txt`, then `a copy 2.txt`; a name already ending in ` copy` counts on.
    public static func duplicate(_ name: String, isTaken: (String) -> Bool) -> String {
        let (base, ext) = split(name)
        let stem = base.replacing(/\ copy( \d+)?$/, with: "")
        return firstFree(isTaken) { $0 == 1 ? "\(stem) copy\(ext)" : "\(stem) copy \($0)\(ext)" }
    }

    /// Finder's Keep Both name: `a.txt` if free, else `a 2.txt`, `a 3.txt`.
    public static func keepBoth(_ name: String, isTaken: (String) -> Bool) -> String {
        let (base, ext) = split(name)
        return firstFree(isTaken) { $0 == 1 ? name : "\(base) \($0)\(ext)" }
    }

    /// Finder's Compress name: `a.txt.zip` for one item, `Archive.zip` for several, then ` 2`.
    public static func archive(_ names: [String], isTaken: (String) -> Bool) -> String {
        keepBoth((names.count == 1 ? names[0] : "Archive") + ".zip", isTaken: isTaken)
    }

    /// The name split before its last extension (with the dot); a dotfile has none.
    private static func split(_ name: String) -> (String, String) {
        let ext = (name as NSString).pathExtension
        return ext.isEmpty ? (name, "") : (String(name.dropLast(ext.count + 1)), "." + ext)
    }

    /// The first candidate, counting from 1, that is not taken.
    private static func firstFree(_ isTaken: (String) -> Bool, _ candidate: (Int) -> String) -> String {
        var number = 1
        while isTaken(candidate(number)) { number += 1 }
        return candidate(number)
    }
}
