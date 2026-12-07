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
