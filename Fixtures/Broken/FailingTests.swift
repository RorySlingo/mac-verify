import XCTest
@testable import SampleApp

// Copied into Fixtures/SampleApp/Tests by the self-test. The failure on line 8 must be reported.
final class DeliberateFailureTests: XCTestCase {
    func testDeliberateFailure() {
        let tally = Tally()
        XCTAssertEqual(tally.total, 1)
    }
}
