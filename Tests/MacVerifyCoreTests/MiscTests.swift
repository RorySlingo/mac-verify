import XCTest
@testable import MacVerifyCore

final class ConfigTests: XCTestCase {
    func testDefaults() throws {
        let config = try JSONDecoder().decode(Config.self, from: Data(#"{"scheme": "App"}"#.utf8))
        XCTAssertEqual(config.resolvedPlatform, .ios)
        XCTAssertTrue(config.testsEnabled)
        XCTAssertNil(config.run)
    }

    func testFullConfig() throws {
        let json = """
        {"project": "SampleApp.xcodeproj", "scheme": "SampleApp", "platform": "macos", "test": false,
         "xcodegen": true, "buildSettings": ["SWIFT_TREAT_WARNINGS_AS_ERRORS=YES"],
         "run": {"bundleId": "dev.example", "waitSeconds": 3, "screenshot": false}}
        """
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))
        XCTAssertEqual(config.resolvedPlatform, .macos)
        XCTAssertFalse(config.testsEnabled)
        XCTAssertEqual(config.run?.waitSeconds, 3)
        XCTAssertEqual(config.buildSettings ?? [], ["SWIFT_TREAT_WARNINGS_AS_ERRORS=YES"])
    }
}

final class SimulatorPickerTests: XCTestCase {
    let json = """
    {"devices": {
      "com.apple.CoreSimulator.SimRuntime.iOS-17-5": [
        {"udid": "OLD-16", "name": "iPhone 16", "state": "Shutdown", "isAvailable": true}
      ],
      "com.apple.CoreSimulator.SimRuntime.iOS-18-2": [
        {"udid": "IPAD", "name": "iPad Air 11-inch (M2)", "isAvailable": true},
        {"udid": "GONE", "name": "iPhone 15", "isAvailable": false},
        {"udid": "NEW-PRO", "name": "iPhone 16 Pro", "isAvailable": true}
      ],
      "com.apple.CoreSimulator.SimRuntime.watchOS-11-2": [
        {"udid": "WATCH", "name": "Apple Watch Series 10 (46mm)", "isAvailable": true}
      ]
    }}
    """

    func testPicksFirstIPhoneOnNewestRuntime() throws {
        let picked = try SimulatorPicker.pick(json: Data(json.utf8), preferredName: nil)
        XCTAssertEqual(picked, SimulatorPicker.Picked(udid: "NEW-PRO", name: "iPhone 16 Pro", runtime: "iOS 18.2"))
    }

    func testPreferredNameWinsEvenOnOlderRuntime() throws {
        let picked = try SimulatorPicker.pick(json: Data(json.utf8), preferredName: "iPhone 16")
        XCTAssertEqual(picked?.udid, "OLD-16")
        XCTAssertEqual(picked?.runtime, "iOS 17.5")
    }

    func testNoIPhone() throws {
        XCTAssertNil(try SimulatorPicker.pick(json: Data(#"{"devices": {}}"#.utf8), preferredName: nil))
    }
}

final class SummaryRendererTests: XCTestCase {
    func testFailedSummary() {
        let result = VerifyResult(
            status: .failed, commit: "0123456789abcdef", branch: "feature/x", startedAt: "2026-12-06T10:00:00Z",
            durationSeconds: 75,
            steps: [Step(name: "build", status: .failed, durationSeconds: 70, log: "logs/build.log")],
            diagnostics: [Diagnostic(severity: .error, file: "Sources/A.swift", line: 4, column: 2, message: "boom")],
            tests: nil,
            run: nil,
            environment: [:])
        let md = SummaryRenderer.markdown(result)
        XCTAssertTrue(md.hasPrefix("## macverify: FAILED"))
        XCTAssertTrue(md.contains("Commit `0123456789`"))
        XCTAssertTrue(md.contains("1m 15s total"))
        XCTAssertTrue(md.contains("- `Sources/A.swift:4:2` boom"))
    }

    func testResultRoundTripsThroughJSON() throws {
        let result = VerifyResult(
            status: .succeeded, commit: nil, branch: nil, startedAt: "t", durationSeconds: 1, steps: [], diagnostics: [],
            tests: TestSummary(total: 1, passed: 1, failed: 0, skipped: 0, failures: []),
            run: RunReport(platform: "ios", launched: true, aliveAfterWait: true, waitedSeconds: 5, crashed: false,
                           screenshots: ["screenshots/launch.png"]),
            environment: ["xcode": "Xcode 16.4"])
        let decoded = try JSONDecoder().decode(VerifyResult.self, from: try result.encoded())
        XCTAssertEqual(decoded, result)
        XCTAssertEqual(decoded.schema, 1)
    }
}
