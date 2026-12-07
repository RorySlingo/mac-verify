## macverify: FAILED
Commit `16cfd028c1`, branch `main`, 1m 31s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 3 s |
| build | succeeded | 18 s |
| test | failed | 1m 08s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
