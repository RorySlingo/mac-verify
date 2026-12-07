## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/, failing/ and failing-swift-testing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47814338309

### Fixture: pass
## macverify: SUCCEEDED
Commit `1b728d2ee4`, branch `main`, 8m 22s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 8 s |
| build | succeeded | 20 s |
| test | succeeded | 3m 01s |
| run | succeeded | 4m 52s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `1b728d2ee4`, branch `main`, 18 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 1 s |
| destination | succeeded | 2 s |
| build | failed | 15 s |

### Errors (1)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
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

### Fixture: failing-swift-testing
## macverify: FAILED
Commit `1b728d2ee4`, branch `main`, 1m 11s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 2 s |
| build | succeeded | 12 s |
| test | failed | 56 s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateSwiftTestingFailure/tallyStartsAtOne()` at `FailingSwiftTests.swift:8`: Expectation failed: (tally.total → 0) == 1
