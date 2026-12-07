# mac-verify

Lets agents that work in Linux cloud containers verify iOS and macOS apps on real Xcode without a person in the loop. The agent pushes, `macverify` builds, tests and launches the app on a Mac, and the agent reads structured results with nothing but `git`.

It runs on GitHub's hosted macOS runners today. The same `macverify` binary is meant to run later on an always-on Mac mini behind an MCP server, where it answers in seconds instead of minutes.

```
agent (Linux)                 GitHub Actions, macos-15                 agent (Linux)
git push ───────────────────▶ macverify all                            scripts/mv-wait
                              ├─ xcodegen (optional)                   ├─ git fetch macverify-results
                              ├─ xcodebuild build-for-testing          ├─ results/<sha>/summary.md
                              ├─ xcodebuild test-without-building      ├─ results/<sha>/result.json
                              ├─ simctl install, launch, screenshot    └─ exit 0 / 1 / 2 / 3
                              └─ publish to macverify-results ────────▶
```

## What an agent gets back

`result.json` (schema 1), plus `summary.md`, the last 400 lines of each log, `screenshots/launch.png` and any crash reports:

```json
{
  "status": "failed",
  "commit": "4f1c…",
  "steps": [{ "name": "build", "status": "failed", "durationSeconds": 212.4, "log": "logs/build.log" }],
  "diagnostics": [
    { "severity": "error", "file": "Sources/SettingsView.swift", "line": 42, "column": 17,
      "message": "cannot find 'toggleRow' in scope", "target": "MyApp" }
  ],
  "tests": { "total": 48, "passed": 47, "failed": 1, "skipped": 0,
             "failures": [{ "test": "TallyTests/testAdd()", "file": "Tests/TallyTests.swift", "line": 8, "message": "XCTAssertEqual failed: …" }] },
  "run": { "launched": true, "aliveAfterWait": true, "crashed": false, "screenshots": ["screenshots/launch.png"], "logTail": ["…"] }
}
```

`status` is `succeeded`, `failed` (the code is wrong) or `error` (the verifier could not do its job, such as no simulator). Paths are relative to the repository root.

## Adopting it in an app repository

1. Add `.macverify.json` at the repository root:

   ```json
   {
     "project": "MyApp.xcodeproj",
     "scheme": "MyApp",
     "run": { "bundleId": "com.example.myapp", "waitSeconds": 5 }
   }
   ```

   All keys: `project` or `workspace` (or neither, for a Swift package), `scheme`, `platform` (`ios` default, or `macos`), `destination` (default: the newest iOS runtime's first iPhone), `device` (a preferred simulator name), `workingDirectory`, `xcodegen` (run `xcodegen generate` first), `test` (default true), `testPlan`, `buildSettings` (extra `KEY=VALUE`), and `run` (`bundleId`, `waitSeconds`, `screenshot`). Leave `run` out to skip launching.

2. Add `.github/workflows/verify.yml` (also in [examples/verify.yml](examples/verify.yml)):

   ```yaml
   name: verify
   on:
     push:
       branches-ignore: [macverify-results]
     workflow_dispatch:
   permissions:
     contents: write
   jobs:
     verify:
       uses: RorySlingo/mac-verify/.github/workflows/verify.yml@ddfd6976e5e2d86dadc9aa7e4ec2309033ca4ab7 # v0.1.0
   ```

   That hash is release v0.1.0. For a later release, use its tag's commit (`git ls-remote https://github.com/RorySlingo/mac-verify refs/tags/vX.Y.Z`). Never point it at `main`: whoever can push to `main` could then run code in every app repository's CI. Each release's workflow builds `macverify` from its own tag, so the two always match.

   Inputs: `config`, `command` (`all`, `build`, `test`, `run`), `runner`, `xcode`, `tool-ref`, `publish-results`.

3. Copy [scripts/mv-wait](scripts/mv-wait) into the app repository's `scripts/`, and add `.macverify/` to `.gitignore`.

4. Paste [docs/agent-instructions.md](docs/agent-instructions.md) into the repository's `CLAUDE.md`.

If this repository is private, calling its workflow from another repository needs Settings → Actions → General → Access → "Accessible from repositories owned by the user". Checking out the tool inside that workflow also needs it to be readable: making mac-verify public is the simplest route.

## Releases and supply chain

- Every third-party action is pinned to a full commit hash, with its version in a comment. Dependabot (`.github/dependabot.yml`) opens a pull request when one has a new release.
- Releases are made by CI, not by hand. To release, bump `VERSION` (such as `0.2.0`) and set the `tool-ref` default in `.github/workflows/verify.yml` to the matching tag (`v0.2.0`) in the same commit, and push it to `main`. When both self-test jobs pass, the `release` job tags that commit and publishes a GitHub release. If `VERSION` already has a tag, it does nothing. App repositories move to a release by changing their pinned hash.
- Protect the repository under Settings → Rules → Rulesets: on `main`, block force pushes and deletion; on tags `v*`, block updates and deletion, so a released tag can never be moved.

## The agent loop

```bash
git push -u origin HEAD
scripts/mv-wait            # blocks until results for HEAD exist; run it in the background
```

`mv-wait` exits 0 when verification succeeded, 1 when it failed, 2 on a verifier or CI error and 3 on timeout. It prints `summary.md` and leaves everything in `.macverify/results/<sha>/`. Results come over `git fetch`, so it works in sessions where the GitHub CLI has no token.

When CI dies before it can publish (at checkout, say), mv-wait notices through the GitHub Actions API, which needs no token for public repositories, and prints the failed jobs and steps with a link to the logs instead of waiting out its timeout.

## Running macverify yourself

On a Mac with Xcode:

```bash
swift build -c release
.build/release/macverify all --config .macverify.json --out macverify-out
```

`macverify parse-log build.log` prints the diagnostics in any saved xcodebuild log, and works on Linux.

## How it is tested

- `swift test` covers the parsers, the simulator picker and the summary, and runs on Linux and macOS.
- `.github/workflows/selftest.yml` runs `macverify` against `Fixtures/SampleApp` on a real macOS runner three ways: the healthy app must pass, with tests and a launch screenshot; a compile error copied in from `Fixtures/Broken` must be reported at `Sources/BrokenCode.swift:4`; a failing test must be reported at `Tests/FailingTests.swift:8`.
- `scripts/publish-results` and `scripts/mv-wait` were exercised against a local git remote, including four concurrent publishers, and mv-wait's CI-failure report against a real failed run.

## Roadmap

1. **Now:** hosted macOS runners, results over git. Minutes per round trip, no human needed.
2. **Mac mini:** a self-hosted runner on the mini: same workflow, warm DerivedData, much faster.
3. **MCP server on the mini:** expose `build`, `test`, `launch_app`, `screenshot`, `ui_tree`, `tap` and `type` as tools that answer in seconds, wrapping this binary, `simctl` and `idb`, with Tart VMs for isolation.
4. **Ledger and approvals:** the `macverify-results` branch already records which commits passed; add dependency flags and a snapshot approval page.
