## macverify: FAILED
Commit `1b728d2ee4`, branch `main`, 1m 21s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 3 s |
| build | succeeded | 13 s |
| test | failed | 1m 04s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
