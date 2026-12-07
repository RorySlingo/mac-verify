## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/, failing/ and failing-swift-testing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47891577747

### Fixture: pass
## macverify: SUCCEEDED
Commit `f912713deb`, branch `main`, 6m 53s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 26 s |
| build | succeeded | 31 s |
| test | succeeded | 4m 11s |
| run | succeeded | 1m 44s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `f912713deb`, branch `main`, 26 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 2 s |
| build | failed | 22 s |

### Errors (1)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
## macverify: FAILED
Commit `f912713deb`, branch `main`, 2m 33s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 4 s |
| build | succeeded | 18 s |
| test | failed | 2m 10s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")

### Fixture: failing-swift-testing
## macverify: FAILED
Commit `f912713deb`, branch `main`, 1m 55s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 4 s |
| build | succeeded | 25 s |
| test | failed | 1m 25s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateSwiftTestingFailure/tallyStartsAtOne()` at `FailingSwiftTests.swift:8`: Expectation failed: (tally.total → 0) == 1
