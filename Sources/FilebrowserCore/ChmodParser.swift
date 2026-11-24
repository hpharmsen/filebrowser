import Foundation

/// Why a chmod input was rejected (R32).
public enum ChmodError: Error, Equatable, Sendable {
    case empty, invalid
}

/// Turns chmod(1) input, octal or symbolic, into a new mode (R32, AS20).
public enum ChmodParser {
    private static let whoBits: [Character: mode_t] = ["a": 0o6777, "u": 0o4700, "g": 0o2070, "o": 0o007]

    /// The permission bits after applying `text` to `mode`.
    public static func apply(_ text: String, to mode: mode_t, umask: mode_t, isDirectory: Bool = false) throws(ChmodError) -> mode_t {
        let input = Array(text.trimmingCharacters(in: .whitespacesAndNewlines))
        guard let start = input.first else { throw .empty }
        if start.isASCII && start.isNumber {
            guard (3...4).contains(input.count), input.allSatisfy({ ("0"..."7").contains($0) }) else { throw .invalid }
            return mode_t(String(input), radix: 8)!
        }
        // Port of BSD setmode(3)/getmode(3), so results match /bin/chmod.
        let old = mode & 0o7777, canX = isDirectory || old & 0o111 != 0
        var new = old, i = 0
        while true {
            var who: mode_t = 0
            while i < input.count, let bits = whoBits[input[i]] { who |= bits; i += 1 }
            repeat {
                guard i < input.count, "+-=".contains(input[i]) else { throw .invalid }
                let op = input[i]
                var opWho = who, perm: mode_t = 0, permX: mode_t = 0
                i += 1
                perms: while i < input.count {
                    // Set-id and sticky are ignored when only "other" is named.
                    let special = who == 0 || who & ~0o007 != 0
                    switch input[i] {
                    case "r": perm |= 0o444
                    case "w": perm |= 0o222
                    case "x": perm |= 0o111
                    case "X": permX = 0o111
                    case "s": if special { perm |= 0o6000 }
                    case "t": if special { opWho |= 0o1000; perm |= 0o1000 }
                    default: break perms
                    }
                    i += 1
                }
                // Without a who, only bits clear in the umask are touched.
                let target = opWho != 0 ? opWho : ~umask
                switch op {
                case "=": new = new & ~(opWho != 0 ? opWho : 0o6777) | target & perm
                case "+": new |= target & perm
                default: new &= ~(target & perm)
                }
                if permX != 0 && canX { new |= target & permX }
            } while i < input.count && input[i] != ","
            if i == input.count { return new & 0o7777 }
            i += 1
        }
    }
}
