## macverify: FAILED
Commit `c83f4180c9`, branch `main`, 1m 53s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 4 s |
| build | succeeded | 17 s |
| test | failed | 1m 30s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
