## Verifying on a Mac (macverify)

You work in a Linux container and cannot run Xcode. CI builds, tests and launches the app on a macOS runner for every pushed commit, and publishes the results to the `macverify-results` branch. Do not wait for a person to check on a Mac.

After each meaningful change:

1. Commit and push: `git push -u origin HEAD`.
2. Run `scripts/mv-wait` **in the background** (it can take 5 to 20 minutes) and carry on with independent work. It exits 0 succeeded, 1 failed, 2 verifier error, 3 timed out.
3. When it exits, read `.macverify/results/<sha>/summary.md`, and `result.json` for detail:
   - `diagnostics`: compiler errors and warnings with `file`, `line`, `column`. Fix every error.
   - `tests.failures`: failing tests with `file` and `line`.
   - `run`: whether the app launched and kept running. Look at `screenshots/launch.png` to check the first screen looks right, and read `crashes/` if it crashed.
   - `steps[].note` and `logs/*.log` when nothing else explains a failure.
4. Fix, push again and repeat until `succeeded`.

Rules:

- A task that touches app code is not done until macverify reports `succeeded` for its last commit.
- Never mark something verified on the basis of a Linux build alone.
- Status `error` means the verifier itself broke (no simulator, bad `.macverify.json`). Say so in your report instead of changing app code to work around it.
- You may start dependent work on a pushed commit before its results arrive. If the results come back failed, fix that commit first, then rebase the dependent work onto the fix.
- Add tests for behaviour you change; `result.json` only reports what tests check.
