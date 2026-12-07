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
