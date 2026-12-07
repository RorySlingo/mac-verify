## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/ and failing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47811741954

### Fixture: pass
## macverify: SUCCEEDED
Commit `fdf128fc73`, branch `main`, 9m 34s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 36 s |
| build | succeeded | 25 s |
| test | succeeded | 4m 16s |
| run | succeeded | 4m 17s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `fdf128fc73`, branch `main`, 26 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 1 s |
| destination | succeeded | 3 s |
| build | failed | 22 s |

### Errors (1)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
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
