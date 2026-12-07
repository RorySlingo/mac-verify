## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/ and failing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47809142323

### Fixture: pass
## macverify: SUCCEEDED
Commit `c83f4180c9`, branch `main`, 9m 46s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 31 s |
| build | succeeded | 32 s |
| test | succeeded | 2m 58s |
| run | succeeded | 5m 44s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `c83f4180c9`, branch `main`, 22 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 1 s |
| build | failed | 19 s |

### Errors (1)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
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
