import XCTest
@testable import SampleApp

final class TallyTests: XCTestCase {
    func testStartsAtZero() {
        XCTAssertEqual(Tally().total, 0)
    }

    func testAddAccumulates() {
        var tally = Tally()
        tally.add(2)
        tally.add(3)
        XCTAssertEqual(tally.total, 5)
    }
}
