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
