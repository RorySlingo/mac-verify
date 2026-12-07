import Foundation

/// Extracts compiler diagnostics and test failures from raw xcodebuild output.
///
/// This works with any Xcode version and is the primary source of file and line
/// numbers. xcresult data (see `XCResult`) is merged in on top.
public enum LogParser {
    public struct Parsed: Equatable {
        public var diagnostics: [Diagnostic]
        public var testFailures: [TestFailure]
    }

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // Patterns are constants; a failure here is a programming error caught by the tests.
        return try! NSRegularExpression(pattern: pattern, options: [])
    }

    private static let ansi = regex("\u{1B}\\[[0-9;]*[A-Za-z]")
    // Swift Testing: "✘ Test deliberateFailure() recorded an issue at FailingTests.swift:8:5: Expectation failed: ..."
    private static let swiftTesting = regex(#"Test (.+?) recorded an issue at (.+?):(\d+):(\d+): (.+)$"#)
    // XCTest: "/path/FooTests.swift:8: error: -[Module.FooTests testBar] : XCTAssertEqual failed: ..."
    private static let xctest = regex(#"^(.+?):(\d+): error: -\[([^\s\]]+) ([^\s\]]+)\] : (.+)$"#)
    // Compiler: "/path/Foo.swift:12:5: error: cannot find 'x' in scope" (column optional)
    private static let located = regex(#"^(.+?):(\d+):(?:(\d+):)? (error|warning): (.+)$"#)
    // Unlocated: "error: ...", "xcodebuild: error: ...", "clang: error: ..."
    private static let bare = regex(#"^(?:[\w.-]+: )?(error|warning): (.+)$"#)

    public static func parse(_ log: String, root: String? = nil) -> Parsed {
        var diagnostics: [Diagnostic] = []
        var seenDiagnostics = Set<Diagnostic>()
        var failures: [TestFailure] = []
        var seenFailures = Set<TestFailure>()

        func addDiagnostic(_ d: Diagnostic) {
            if seenDiagnostics.insert(d).inserted { diagnostics.append(d) }
        }
        func addFailure(_ f: TestFailure) {
            if seenFailures.insert(f).inserted { failures.append(f) }
        }

        // An unlocated error ending in ":" (such as "Could not resolve package dependencies:")
        // puts its detail on the indented lines that follow; those are appended to it.
        var continuing: Int?
        var continuationLines = 0

        for raw in log.split(omittingEmptySubsequences: false, whereSeparator: { $0.isNewline }) {
            let unstyled = stripANSI(String(raw))
            let line = unstyled.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                continuing = nil
                continue
            }
            if let index = continuing {
                if (unstyled.hasPrefix(" ") || unstyled.hasPrefix("\t")) && continuationLines < 5 {
                    diagnostics[index].message += " " + line
                    continuationLines += 1
                    continue
                }
                continuing = nil
            }

            if let g = match(swiftTesting, line) {
                addFailure(TestFailure(test: g[1] ?? "unknown", file: relative(g[2] ?? "", root: root),
                                line: Int(g[3] ?? ""), message: g[5] ?? ""))
                continue
            }
            if let g = match(xctest, line) {
                let suite = (g[3] ?? "").split(separator: ".").last.map(String.init) ?? (g[3] ?? "")
                addFailure(TestFailure(test: "\(suite)/\(g[4] ?? "")", file: relative(g[1] ?? "", root: root),
                                line: Int(g[2] ?? ""), message: g[5] ?? ""))
                continue
            }
            if let g = match(located, line) {
                let path = g[1] ?? ""
                let known = !(path.isEmpty || path == "<unknown>")
                addDiagnostic(Diagnostic(severity: g[4] == "warning" ? .warning : .error,
                               file: known ? relative(path, root: root) : nil,
                               line: known ? Int(g[2] ?? "") : nil,
                               column: known ? g[3].flatMap { Int($0) } : nil,
                               message: g[5] ?? ""))
                continue
            }
            if let g = match(bare, line) {
                let message = g[2] ?? ""
                let before = diagnostics.count
                addDiagnostic(Diagnostic(severity: g[1] == "warning" ? .warning : .error, message: message))
                if message.hasSuffix(":") && diagnostics.count > before {
                    continuing = diagnostics.count - 1
                    continuationLines = 0
                }
                continue
            }
            if line.hasPrefix("Undefined symbols for architecture") || (line.hasPrefix("ld: ") && !line.hasPrefix("ld: warning")) {
                addDiagnostic(Diagnostic(severity: .error, message: line))
            }
        }
        return Parsed(diagnostics: diagnostics, testFailures: failures)
    }

    /// Strips `root/` from absolute paths inside the repository.
    public static func relative(_ path: String, root: String?) -> String {
        guard let root = root, !root.isEmpty else { return path }
        let prefix = root.hasSuffix("/") ? root : root + "/"
        if path.hasPrefix(prefix) { return String(path.dropFirst(prefix.count)) }
        // macOS sometimes reports /private/var/... for /var/... paths.
        if path.hasPrefix("/private" + prefix) { return String(path.dropFirst(("/private" + prefix).count)) }
        return path
    }

    static func stripANSI(_ s: String) -> String {
        let ns = s as NSString
        return ansi.stringByReplacingMatches(in: s, options: [], range: NSRange(location: 0, length: ns.length), withTemplate: "")
    }

    static func match(_ re: NSRegularExpression, _ s: String) -> [String?]? {
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, options: [], range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? nil : ns.substring(with: r)
        }
    }

    /// The last `count` non-empty lines, for showing context when nothing could be parsed.
    public static func tail(_ log: String, count: Int) -> [String] {
        let lines = log.split(whereSeparator: { $0.isNewline }).map { stripANSI(String($0)) }
        return Array(lines.suffix(count))
    }
}
