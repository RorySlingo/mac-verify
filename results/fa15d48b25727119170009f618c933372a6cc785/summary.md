## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/ and failing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47774745360

### Fixture: pass
## macverify: SUCCEEDED
Commit `fa15d48b25`, branch `main`, 7m 36s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 10 s |
| build | succeeded | 26 s |
| test | succeeded | 3m 29s |
| run | succeeded | 3m 30s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `fa15d48b25`, branch `main`, 32 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 1 s |
| destination | succeeded | 2 s |
| build | failed | 29 s |

### Errors (1)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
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
