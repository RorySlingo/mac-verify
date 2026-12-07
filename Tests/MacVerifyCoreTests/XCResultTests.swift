import XCTest
@testable import MacVerifyCore

/// The JSON here follows Xcode 16's xcresulttool output as documented by `xcresulttool help`.
/// The self-test workflow checks the same code against real bundles on a macOS runner.
final class XCResultTests: XCTestCase {
    let root = "/Users/runner/work/app/app"

    func testBuildResults() throws {
        let json = """
        {
          "actionTitle": "Build SampleApp",
          "status": "failed",
          "errorCount": 1,
          "warningCount": 1,
          "errors": [{
            "issueType": "Swift Compiler Error",
            "message": "Cannot convert value of type 'String' to specified type 'Int'",
            "targetName": "SampleApp",
            "sourceURL": "file:///Users/runner/work/app/app/Sources/Broken%20Code.swift#EndingColumnNumber=40&EndingLineNumber=3&StartingColumnNumber=22&StartingLineNumber=3"
          }],
          "warnings": [{ "issueType": "Warning", "message": "Some warning" }]
        }
        """
        let diags = try XCResult.buildDiagnostics(Data(json.utf8), root: root)
        XCTAssertEqual(diags.count, 2)
        XCTAssertEqual(diags[0], Diagnostic(severity: .error, file: "Sources/Broken Code.swift", line: 4, column: 23,
                                            message: "Cannot convert value of type 'String' to specified type 'Int'",
                                            target: "SampleApp"))
        XCTAssertEqual(diags[1].severity, .warning)
        XCTAssertNil(diags[1].file)
    }

    func testEmptyBuildResults() throws {
        XCTAssertEqual(try XCResult.buildDiagnostics(Data("{}".utf8), root: root), [])
    }

    func testTestSummary() throws {
        let json = """
        {
          "result": "Failed",
          "totalTestCount": 3,
          "passedTests": 2,
          "failedTests": 1,
          "skippedTests": 0,
          "expectedFailures": 0,
          "testFailures": [{
            "testName": "testDeliberateFailure()",
            "targetName": "SampleAppTests",
            "failureText": "XCTAssertEqual failed: (\\"0\\") is not equal to (\\"1\\")",
            "testIdentifier": 1,
            "testIdentifierString": "DeliberateFailureTests/testDeliberateFailure()"
          }]
        }
        """
        let summary = try XCResult.testSummary(Data(json.utf8))
        XCTAssertEqual(summary.total, 3)
        XCTAssertEqual(summary.passed, 2)
        XCTAssertEqual(summary.failed, 1)
        XCTAssertEqual(summary.failures.first?.test, "DeliberateFailureTests/testDeliberateFailure()")
        XCTAssertEqual(summary.failures.first?.target, "SampleAppTests")
    }

    func testMergeAddsLocationsFromLog() {
        let summary = TestSummary(total: 3, passed: 2, failed: 1, skipped: 0, failures: [
            TestFailure(test: "DeliberateFailureTests/testDeliberateFailure()", target: "SampleAppTests", message: "failed"),
        ])
        let fromLog = [
            TestFailure(test: "DeliberateFailureTests/testDeliberateFailure", file: "Tests/FailingTests.swift", line: 8, message: "x"),
            TestFailure(test: "OtherTests/testOther", file: "Tests/Other.swift", line: 2, message: "y"),
        ]
        let merged = XCResult.merge(summary: summary, logFailures: fromLog)
        XCTAssertEqual(merged?.failures.first?.file, "Tests/FailingTests.swift")
        XCTAssertEqual(merged?.failures.first?.line, 8)
        XCTAssertEqual(merged?.failures.first?.message, "failed")
        XCTAssertEqual(merged?.failures.count, 2)
        XCTAssertEqual(merged?.failed, 2)
    }

    func testMergeWithoutSummaryUsesLog() {
        XCTAssertNil(XCResult.merge(summary: nil, logFailures: []))
        let merged = XCResult.merge(summary: nil, logFailures: [TestFailure(test: "A/testB", message: "m")])
        XCTAssertEqual(merged?.failed, 1)
    }

    func testMergeDiagnosticsSkipsSameMessageInSameFile() {
        let log = [Diagnostic(severity: .error, file: "Sources/A.swift", line: 4, column: 2, message: "boom")]
        let bundle = [
            Diagnostic(severity: .error, file: "Sources/A.swift", line: 5, column: 3, message: "boom"),
            Diagnostic(severity: .error, file: "Sources/B.swift", line: 1, message: "other"),
        ]
        let merged = XCResult.mergeDiagnostics(log: log, xcresult: bundle)
        XCTAssertEqual(merged.map(\.message), ["boom", "other"])
        XCTAssertEqual(merged.first?.line, 4)
    }

    /// Seen on a real runner: the log says "cannot convert…", the result bundle "Cannot convert…".
    func testMergeDiagnosticsIgnoresCapitalisation() {
        let log = [Diagnostic(severity: .error, file: "Sources/BrokenCode.swift", line: 4, column: 24,
                              message: "cannot convert value of type 'String' to specified type 'Int'")]
        let bundle = [Diagnostic(severity: .error, file: "Sources/BrokenCode.swift", line: 4, column: 24,
                                 message: "Cannot convert value of type 'String' to specified type 'Int'", target: "SampleApp")]
        XCTAssertEqual(XCResult.mergeDiagnostics(log: log, xcresult: bundle).count, 1)
    }
}
