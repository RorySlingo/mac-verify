import Foundation

/// Decodes the JSON printed by Xcode 16+'s `xcresulttool`:
///   xcrun xcresulttool get build-results --path X.xcresult
///   xcrun xcresulttool get test-results summary --path X.xcresult
/// Every field is optional so that format drift degrades to "less detail", not a crash.
public enum XCResult {
    struct BuildResults: Decodable {
        var errors: [Issue]?
        var warnings: [Issue]?
    }

    struct Issue: Decodable {
        var issueType: String?
        var message: String?
        var targetName: String?
        var sourceURL: String?
    }

    struct Summary: Decodable {
        var result: String?
        var totalTestCount: Int?
        var passedTests: Int?
        var failedTests: Int?
        var skippedTests: Int?
        var expectedFailures: Int?
        var testFailures: [SummaryFailure]?
    }

    struct SummaryFailure: Decodable {
        var testName: String?
        var targetName: String?
        var failureText: String?
        var testIdentifierString: String?
    }

    /// Line and column numbers in xcresult source URLs are 0-based. The self-test
    /// workflow checks this against a real compile error on a known line.
    public static let sourceURLNumbersAreZeroBased = true

    public static func buildDiagnostics(_ data: Data, root: String?) throws -> [Diagnostic] {
        let results = try JSONDecoder().decode(BuildResults.self, from: data)
        func convert(_ issue: Issue, _ severity: Severity) -> Diagnostic? {
            guard let message = issue.message, !message.isEmpty else { return nil }
            let loc = location(issue.sourceURL, root: root)
            return Diagnostic(severity: severity, file: loc.file, line: loc.line, column: loc.column,
                              message: message, target: issue.targetName)
        }
        return (results.errors ?? []).compactMap { convert($0, .error) }
            + (results.warnings ?? []).compactMap { convert($0, .warning) }
    }

    static func location(_ url: String?, root: String?) -> (file: String?, line: Int?, column: Int?) {
        guard let url = url, !url.isEmpty else { return (nil, nil, nil) }
        let parts = url.split(separator: "#", maxSplits: 1).map(String.init)
        var path = parts[0]
        if path.hasPrefix("file://") { path = String(path.dropFirst("file://".count)) }
        path = path.removingPercentEncoding ?? path
        var line: Int?
        var column: Int?
        let offset = sourceURLNumbersAreZeroBased ? 1 : 0
        if parts.count > 1 {
            for pair in parts[1].split(separator: "&") {
                let kv = pair.split(separator: "=", maxSplits: 1)
                guard kv.count == 2, let value = Int(kv[1]) else { continue }
                if kv[0] == "StartingLineNumber" { line = value + offset }
                if kv[0] == "StartingColumnNumber" { column = value + offset }
            }
        }
        return (LogParser.relative(path, root: root), line, column)
    }

    public static func testSummary(_ data: Data) throws -> TestSummary {
        let s = try JSONDecoder().decode(Summary.self, from: data)
        let failures = (s.testFailures ?? []).map { f in
            TestFailure(test: f.testIdentifierString ?? f.testName ?? "unknown", target: f.targetName,
                        message: f.failureText ?? "")
        }
        let failed = max(s.failedTests ?? 0, failures.count)
        return TestSummary(total: s.totalTestCount ?? 0, passed: s.passedTests ?? 0, failed: failed,
                           skipped: s.skippedTests ?? 0, failures: failures)
    }

    /// Adds file and line from the log to the xcresult failures (which usually lack them),
    /// matching on the test method name. Log failures with no xcresult match are appended.
    public static func merge(summary: TestSummary?, logFailures: [TestFailure]) -> TestSummary? {
        guard var result = summary else {
            if logFailures.isEmpty { return nil }
            return TestSummary(total: 0, passed: 0, failed: logFailures.count, skipped: 0, failures: logFailures)
        }
        var unused = logFailures
        for i in result.failures.indices {
            let name = methodName(result.failures[i].test)
            if let j = unused.firstIndex(where: { methodName($0.test) == name }) {
                let match = unused.remove(at: j)
                if result.failures[i].file == nil { result.failures[i].file = match.file }
                if result.failures[i].line == nil { result.failures[i].line = match.line }
                if result.failures[i].message.isEmpty { result.failures[i].message = match.message }
            }
        }
        result.failures += unused
        result.failed = max(result.failed, result.failures.count)
        return result
    }

    static func methodName(_ test: String) -> String {
        var name = test.split(separator: "/").last.map(String.init) ?? test
        if name.hasSuffix("()") { name = String(name.dropLast(2)) }
        return name
    }

    /// Log diagnostics first (reliable line numbers), then xcresult ones not already present.
    public static func mergeDiagnostics(log: [Diagnostic], xcresult: [Diagnostic]) -> [Diagnostic] {
        func fileName(_ path: String?) -> String? { path.map { ($0 as NSString).lastPathComponent } }
        var out = log
        for d in xcresult {
            let duplicate = out.contains {
                // xcresult capitalises the first letter of compiler messages, so compare case-insensitively.
                $0.severity == d.severity && $0.message.lowercased() == d.message.lowercased()
                    && fileName($0.file) == fileName(d.file)
            }
            if !duplicate { out.append(d) }
        }
        return out
    }
}
