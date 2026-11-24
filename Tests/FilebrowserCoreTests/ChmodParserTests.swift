import Foundation
import Testing
@testable import FilebrowserCore

/// The process umask; set and immediately restored, as there is no plain getter.
private func processUmask() -> mode_t {
    let mask = umask(0o022)
    umask(mask)
    return mask
}

/// Permission bits of the item at `path`.
private func permissions(_ path: String) -> mode_t {
    var info = stat()
    stat(path, &info)
    return info.st_mode & 0o7777
}

@Suite struct ChmodParserTests {
    func apply(_ text: String, _ mode: mode_t, umask: mode_t = 0o022, dir: Bool = false) throws -> mode_t {
        try ChmodParser.apply(text, to: mode, umask: umask, isDirectory: dir)
    }

    @Test func octalReplacesMode() throws {
        #expect(try apply("644", 0o755) == 0o644)
        #expect(try apply("0755", 0o644) == 0o755)
        #expect(try apply("  600 ", 0o644) == 0o600)
    }

    @Test func octalSetsSpecialBits() throws {
        #expect(try apply("4755", 0o644) == 0o4755)
        #expect(try apply("2755", 0o644) == 0o2755)
        #expect(try apply("1777", 0o755, dir: true) == 0o1777)
    }

    @Test func octalIgnoresFileTypeBitsOfInput() throws {
        #expect(try apply("+x", S_IFREG | 0o644) == 0o755)
    }

    @Test func bareOpUsesUmask() throws {
        #expect(try apply("+x", 0o644) == 0o755)
        #expect(try apply("+x", 0o644, umask: 0o077) == 0o744)
        #expect(try apply("-w", 0o666) == 0o466)
        #expect(try apply("=rw", 0o777) == 0o644)
    }

    @Test func symbolicWithWho() throws {
        #expect(try apply("u+x", 0o644) == 0o744)
        #expect(try apply("go-w", 0o666) == 0o644)
        #expect(try apply("a=r", 0o755) == 0o444)
        #expect(try apply("u=rwx,go=", 0o644) == 0o700)
        #expect(try apply("ug+rw", 0o400) == 0o660)
    }

    @Test func multipleClausesAndOps() throws {
        #expect(try apply("u+x,g-w", 0o664) == 0o744)
        #expect(try apply("u+x-w", 0o644) == 0o544)
    }

    @Test func capitalXOnlyForDirectoriesOrExistingExecute() throws {
        #expect(try apply("a+X", 0o644) == 0o644)
        #expect(try apply("a+X", 0o744) == 0o755)
        #expect(try apply("a+X", 0o644, dir: true) == 0o755)
    }

    @Test func setuidSetgidAndSticky() throws {
        #expect(try apply("u+s", 0o755) == 0o4755)
        #expect(try apply("g+s", 0o755) == 0o2755)
        #expect(try apply("o+s", 0o755) == 0o755)
        #expect(try apply("+t", 0o755, dir: true) == 0o1755)
        #expect(try apply("u-s", 0o4755) == 0o755)
    }

    @Test func emptyOpIsNoOp() throws {
        #expect(try apply("+", 0o644) == 0o644)
    }

    @Test(arguments: ["888", "u+q", "u", "x", "12", "07777x", "00755", "u+x,", "+a"])
    func invalidInputThrows(_ text: String) {
        #expect(throws: ChmodError.invalid) { try apply(text, 0o644) }
    }

    @Test(arguments: ["", "   ", "\t\n"])
    func emptyInputThrows(_ text: String) {
        #expect(throws: ChmodError.empty) { try apply(text, 0o644) }
    }

    static let shellCases: [(String, mode_t, Bool)] = [
        "+x", "-x", "u+x", "go-w", "a=r", "u+x,g-w", "=rw", "-w", "=", "+",
        "u=rwx,go=", "o+X", "a+X", "a-X", "=X", "u+x-w", "ug+rw,o-r", "g=rx", "+rwx", "u+rw,=r,o+x",
    ].flatMap { text in
        [0o644, 0o755, 0o600, 0o666, 0o000].map { (text, mode_t($0), false) }
            + [(text, mode_t(0o644), true), (text, mode_t(0o755), true)]
    } + [("+t", 0o755, true), ("o-t", 0o1777, true), ("u+s", 0o755, false), ("u-s", 0o4755, false)]

    /// The parser agrees with /bin/chmod, using the real process umask (AS20).
    @Test func matchesBinChmod() throws {
        let tmp = try TempDir()
        let mask = processUmask()
        var mismatches: [String] = []
        for (index, (text, mode, isDir)) in Self.shellCases.enumerated() {
            let path = (isDir ? try tmp.dir("d\(index)") : try tmp.file("f\(index)")).path
            #expect(chmod(path, mode) == 0)
            let process = try Process.run(URL(filePath: "/bin/chmod"), arguments: ["--", text, path])
            process.waitUntilExit()
            let expected = permissions(path)
            let actual = try? ChmodParser.apply(text, to: mode, umask: mask, isDirectory: isDir)
            if process.terminationStatus != 0 || actual != expected {
                let shown = actual.map { String($0, radix: 8) } ?? "error"
                mismatches.append("\(text) on \(String(mode, radix: 8))\(isDir ? " dir" : ""): "
                    + "chmod \(String(expected, radix: 8)) status \(process.terminationStatus), parser \(shown)")
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.joined(separator: "\n"))")
    }
}
