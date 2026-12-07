import XCTest
@testable import MacVerifyCore

final class LogParserTests: XCTestCase {
    let root = "/Users/runner/work/app/app"

    func testCompilerErrorWithColumnIsMadeRelative() {
        let log = "/Users/runner/work/app/app/Sources/Foo.swift:12:5: error: cannot find 'bar' in scope"
        let parsed = LogParser.parse(log, root: root)
        XCTAssertEqual(parsed.diagnostics, [
            Diagnostic(severity: .error, file: "Sources/Foo.swift", line: 12, column: 5, message: "cannot find 'bar' in scope"),
        ])
    }

    func testRepeatedDiagnosticsAreReportedOnce() {
        let line = "/Users/runner/work/app/app/Sources/Foo.swift:3:1: warning: variable 'x' was never used"
        let parsed = LogParser.parse([line, "", line].joined(separator: "\n"), root: root)
        XCTAssertEqual(parsed.diagnostics.count, 1)
        XCTAssertEqual(parsed.diagnostics.first?.severity, .warning)
    }

    func testColourCodesAndIndentationAreIgnored() {
        let log = "   \u{1B}[1m/tmp/x/A.swift:4:2: \u{1B}[31merror: \u{1B}[0mexpected '}'"
        let parsed = LogParser.parse(log, root: "/tmp/x")
        XCTAssertEqual(parsed.diagnostics.first?.file, "A.swift")
        XCTAssertEqual(parsed.diagnostics.first?.message, "expected '}'")
    }

    func testNotesAreDropped() {
        let log = "/tmp/x/A.swift:4:2: note: did you mean 'foo'?"
        XCTAssertTrue(LogParser.parse(log, root: "/tmp/x").diagnostics.isEmpty)
    }

    func testUnknownLocationHasNoFile() {
        let parsed = LogParser.parse("<unknown>:0: error: unable to load standard library", root: root)
        XCTAssertEqual(parsed.diagnostics.first?.file, nil)
        XCTAssertEqual(parsed.diagnostics.first?.line, nil)
        XCTAssertEqual(parsed.diagnostics.first?.message, "unable to load standard library")
    }

    func testBareXcodebuildError() {
        let parsed = LogParser.parse("xcodebuild: error: Unable to find a destination matching the provided destination specifier:", root: root)
        XCTAssertEqual(parsed.diagnostics, [
            Diagnostic(severity: .error, message: "Unable to find a destination matching the provided destination specifier:"),
        ])
    }

    /// From a real run: the reason is on the indented line after the error.
    func testErrorDetailOnFollowingIndentedLines() {
        let log = """
        Resolve Package Graph
        package 'pixelkit' is using Swift tools version 6.2.0 but the installed version is 6.1.0

        xcodebuild: error: Could not resolve package dependencies:
          package 'pixelkit' is using Swift tools version 6.2.0 but the installed version is 6.1.0

          unrelated indented line after a blank
        """
        XCTAssertEqual(LogParser.parse(log, root: root).diagnostics, [
            Diagnostic(severity: .error, message: "Could not resolve package dependencies: package 'pixelkit' is using Swift tools version 6.2.0 but the installed version is 6.1.0"),
        ])
    }

    func testLinkerErrors() {
        let log = """
        Undefined symbols for architecture arm64:
        ld: symbol(s) not found for architecture arm64
        ld: warning: ignoring duplicate libraries
        """
        let diagnostics = LogParser.parse(log, root: root).diagnostics
        XCTAssertEqual(diagnostics.filter { $0.severity == .error }.map(\.message),
                       ["Undefined symbols for architecture arm64:", "ld: symbol(s) not found for architecture arm64"])
        XCTAssertEqual(diagnostics.filter { $0.severity == .warning }.map(\.message), ["ignoring duplicate libraries"])
    }

    func testXCTestFailureBecomesTestFailureNotDiagnostic() {
        let log = #"/Users/runner/work/app/app/Tests/FailingTests.swift:8: error: -[SampleAppTests.DeliberateFailureTests testDeliberateFailure] : XCTAssertEqual failed: ("0") is not equal to ("1")"#
        let parsed = LogParser.parse(log, root: root)
        XCTAssertTrue(parsed.diagnostics.isEmpty)
        XCTAssertEqual(parsed.testFailures, [
            TestFailure(test: "DeliberateFailureTests/testDeliberateFailure", file: "Tests/FailingTests.swift", line: 8,
                        message: #"XCTAssertEqual failed: ("0") is not equal to ("1")"#),
        ])
    }

    func testSwiftTestingIssue() {
        let log = "✘ Test totalStartsAtZero() recorded an issue at TallyTests.swift:14:9: Expectation failed: (tally.total → 1) == 0"
        let parsed = LogParser.parse(log, root: root)
        XCTAssertEqual(parsed.testFailures.first?.test, "totalStartsAtZero()")
        XCTAssertEqual(parsed.testFailures.first?.file, "TallyTests.swift")
        XCTAssertEqual(parsed.testFailures.first?.line, 14)
        XCTAssertTrue(parsed.diagnostics.isEmpty)
    }

    func testPrivatePrefixIsStripped() {
        XCTAssertEqual(LogParser.relative("/private/var/folders/x/A.swift", root: "/var/folders/x"), "A.swift")
        XCTAssertEqual(LogParser.relative("/elsewhere/A.swift", root: "/var/folders/x"), "/elsewhere/A.swift")
    }

    func testTail() {
        XCTAssertEqual(LogParser.tail("a\nb\n\nc\n", count: 2), ["b", "c"])
    }
}
