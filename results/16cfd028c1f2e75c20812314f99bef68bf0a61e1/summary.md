## selftest: SUCCEEDED
Each fixture's result.json is in pass/, broken/ and failing/. A fixture can say "failed" on purpose; the selftest status is what counts.
Run: https://github.com/RorySlingo/mac-verify/actions/runs/47773055233

### Fixture: pass
## macverify: SUCCEEDED
Commit `16cfd028c1`, branch `main`, 8m 36s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 1m 13s |
| build | succeeded | 25 s |
| test | succeeded | 3m 39s |
| run | succeeded | 3m 18s |

### Tests: 2 passed, 0 failed, 0 skipped

### Run
Launched `dev.macverify.sample` on iPhone 17 Pro (iOS 26.2). Still running after 5 s. No crash detected.
Screenshots: `screenshots/launch.png`

### Fixture: broken
## macverify: FAILED
Commit `16cfd028c1`, branch `main`, 22 s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 1 s |
| build | failed | 18 s |

**build:** Last lines of output:
```
    cd /Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp
    
/Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp/Sources/BrokenCode.swift:4:24: error: cannot convert value of type 'String' to specified type 'Int'
let brokenValue: Int = "not a number"
                       ^~~~~~~~~~~~~~
note: Removed stale file '/Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp/.macverify/DerivedData/Build/Products/Debug-iphonesimulator/SampleApp.app/Frameworks'
note: Removed stale file '/Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp/.macverify/DerivedData/Build/Products/Debug-iphonesimulator/SampleApp.app/PlugIns'
Result bundle written to path:
	/Users/runner/work/mac-verify/mac-verify/out/broken/xcresult/build.xcresult
** BUILD FAILED **
The following build commands failed:
	SwiftCompile normal arm64 Compiling\ BrokenCode.swift /Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp/Sources/BrokenCode.swift (in target 'SampleApp' from project 'SampleApp')
	SwiftCompile normal arm64 /Users/runner/work/mac-verify/mac-verify/Fixtures/SampleApp/Sources/BrokenCode.swift (in target 'SampleApp' from project 'SampleApp')
	Building project SampleApp with scheme SampleApp
(3 failures)
```

### Errors (2)
- `Sources/BrokenCode.swift:4:24` cannot convert value of type 'String' to specified type 'Int'
- `Sources/BrokenCode.swift:4:24` Cannot convert value of type 'String' to specified type 'Int'

### Fixture: failing
## macverify: FAILED
Commit `16cfd028c1`, branch `main`, 1m 31s total

| Step | Result | Time |
|---|---|---|
| xcodegen | succeeded | 0 s |
| destination | succeeded | 3 s |
| build | succeeded | 18 s |
| test | failed | 1m 08s |

### Tests: 2 passed, 1 failed, 0 skipped
- `DeliberateFailureTests/testDeliberateFailure()` at `Tests/FailingTests.swift:8`: XCTAssertEqual failed: ("0") is not equal to ("1")
