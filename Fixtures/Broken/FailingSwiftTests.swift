import Testing
@testable import SampleApp

// Copied into Fixtures/SampleApp/Tests by the self-test. The failure on line 8 must be reported.
struct DeliberateSwiftTestingFailure {
    @Test func tallyStartsAtOne() {
        let tally = Tally()
        #expect(tally.total == 1)
    }
}
