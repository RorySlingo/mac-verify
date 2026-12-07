## selftest: FAILED
Each fixture's result.json is in pass/, broken/ and failing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47811503385

### macverify swift build (errors and last lines)
```
...
Building for production...
[0/5] Write sources
[2/5] Write swift-version--79AA4F9932D1E87A.txt
[4/6] Compiling MacVerifyCore Config.swift
[5/7] Compiling macverify Shell.swift
[5/7] Write Objects.LinkFileList
[6/7] Linking macverify
Build complete! (14.32s)
```

### macverify swift test (errors and last lines)
```
...
Test Suite 'XCResultTests' started at 2026-12-07 11:36:03.026.
Test Case '-[MacVerifyCoreTests.XCResultTests testBuildResults]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testBuildResults]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testEmptyBuildResults]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testEmptyBuildResults]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeAddsLocationsFromLog]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeAddsLocationsFromLog]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeDiagnosticsIgnoresCapitalisation]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeDiagnosticsIgnoresCapitalisation]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeDiagnosticsSkipsSameMessageInSameFile]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeDiagnosticsSkipsSameMessageInSameFile]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeWithoutSummaryUsesLog]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testMergeWithoutSummaryUsesLog]' passed (0.000 seconds).
Test Case '-[MacVerifyCoreTests.XCResultTests testTestSummary]' started.
Test Case '-[MacVerifyCoreTests.XCResultTests testTestSummary]' passed (0.000 seconds).
Test Suite 'XCResultTests' passed at 2026-12-07 11:36:03.027.
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.001 (0.001) seconds
Test Suite 'mac-verifyPackageTests.xctest' passed at 2026-12-07 11:36:03.027.
	 Executed 25 tests, with 0 failures (0 unexpected) in 0.018 (0.020) seconds
Test Suite 'All tests' passed at 2026-12-07 11:36:03.027.
	 Executed 25 tests, with 0 failures (0 unexpected) in 0.018 (0.024) seconds
◇ Test run started.
↳ Testing Library Version: 124.4
↳ Target Platform: arm64e-apple-macos14.0
✔ Test run with 0 tests passed after 0.001 seconds.
```
