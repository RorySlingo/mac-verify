## macverify: FAILED
Commit `fdf128fc73`, branch `main`, 2m 00s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 4 s |
| build | succeeded | 16 s |
| test | failed | 1m 37s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
