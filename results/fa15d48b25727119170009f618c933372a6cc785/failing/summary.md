## macverify: FAILED
Commit `fa15d48b25`, branch `main`, 1m 54s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 2 s |
| build | succeeded | 11 s |
| test | failed | 1m 39s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
