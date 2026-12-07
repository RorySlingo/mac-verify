import Foundation
import MacVerifyCore

struct Options {
    var test = true
    var runApp = true
}

/// Runs the configured steps and collects everything an agent needs into a `VerifyResult`.
final class Verifier {
    let config: Config
    let root: String
    let out: String
    let workDir: String
    let derivedData: String

    private var steps: [Step] = []
    private var diagnostics: [Diagnostic] = []
    private var tests: TestSummary?
    private var runReport: RunReport?
    private var environment: [String: String] = [:]
    private var destination = ""
    private var simulator: SimulatorPicker.Picked?
    private var testsUnavailable = false

    init(config: Config, root: String, out: String) {
        self.config = config
        self.root = root
        self.out = out
        let base = URL(fileURLWithPath: root)
        workDir = base.appendingPathComponent(config.workingDirectory ?? ".").standardizedFileURL.path
        derivedData = base.appendingPathComponent(".macverify/DerivedData").path
    }

    func verify(_ options: Options) -> VerifyResult {
        let started = Date()
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        collectEnvironment()

        var ready = true
        if config.xcodegen == true {
            ready = step("xcodegen", logFile: "logs/xcodegen.log") { self.xcodegen() } == .succeeded
        }
        if ready {
            ready = step("destination") { self.resolveDestination() } == .succeeded
        }
        if ready {
            let wantTests = options.test && config.testsEnabled
            let built = step("build", logFile: "logs/build.log") { self.build(forTesting: wantTests) } == .succeeded
            if built && wantTests && !testsUnavailable {
                step("test", logFile: "logs/test.log") { self.runTests() }
            }
            if built && options.runApp && config.run != nil {
                step("run", logFile: "logs/run.log") { self.runApp() }
            }
        }

        return VerifyResult(
            status: VerifyResult.overallStatus(of: steps),
            commit: env("GITHUB_SHA") ?? Shell.firstLine(["git", "-C", root, "rev-parse", "HEAD"]),
            branch: env("GITHUB_HEAD_REF") ?? env("GITHUB_REF_NAME") ?? Shell.firstLine(["git", "-C", root, "rev-parse", "--abbrev-ref", "HEAD"]),
            startedAt: ISO8601DateFormatter().string(from: started),
            durationSeconds: rounded(Date().timeIntervalSince(started)),
            steps: steps,
            diagnostics: diagnostics,
            tests: tests,
            run: runReport,
            environment: environment)
    }

    // MARK: - Steps

    @discardableResult
    private func step(_ name: String, logFile: String? = nil, _ body: () -> (Status, String?)) -> Status {
        say("\(name)...")
        let start = Date()
        let (status, note) = body()
        let duration = rounded(Date().timeIntervalSince(start))
        steps.append(Step(name: name, status: status, durationSeconds: duration, log: logFile, note: note))
        say("\(name): \(status.rawValue) in \(duration) s")
        return status
    }

    private func xcodegen() -> (Status, String?) {
        let r = Shell.run(["xcodegen", "generate"], cwd: workDir, logFile: out + "/logs/xcodegen.log")
        if r.status == 127 { return (.error, "xcodegen is not installed. Install it with `brew install xcodegen`.") }
        return r.ok ? (.succeeded, nil) : (.failed, tailNote(r.output))
    }

    private func resolveDestination() -> (Status, String?) {
        if let d = config.destination {
            destination = d
            if let id = d.components(separatedBy: "id=").dropFirst().first?.components(separatedBy: ",").first {
                simulator = SimulatorPicker.Picked(udid: id, name: "simulator \(id)", runtime: "")
            }
            return (.succeeded, d)
        }
        if config.resolvedPlatform == .macos {
            destination = "platform=macOS"
            return (.succeeded, destination)
        }
        let r = Shell.run(["xcrun", "simctl", "list", "devices", "available", "--json"], includeStderr: false)
        guard r.ok, let picked = try? SimulatorPicker.pick(json: Data(r.output.utf8), preferredName: config.device) else {
            return (.error, "No available iOS simulator found. `xcrun simctl list devices available` returned no iPhone.")
        }
        simulator = picked
        destination = "platform=iOS Simulator,id=\(picked.udid)"
        environment["simulator"] = "\(picked.name) (\(picked.runtime))"
        return (.succeeded, "\(picked.name), \(picked.runtime)")
    }

    private func build(forTesting: Bool) -> (Status, String?) {
        let bundle = resultBundle("build")
        let logPath = out + "/logs/build.log"
        var r = Shell.run(xcodebuild([forTesting ? "build-for-testing" : "build"], resultBundle: bundle), cwd: workDir, logFile: logPath)
        if forTesting && !r.ok && r.output.contains("is not currently configured for the test action") {
            testsUnavailable = true
            say("scheme has no test action; building without tests")
            r = Shell.run(xcodebuild(["build"], resultBundle: resultBundle("build")), cwd: workDir, logFile: logPath)
        }
        var found = LogParser.parse(r.output, root: root).diagnostics
        if let data = xcresulttool(["get", "build-results", "--path", bundle]),
           let fromBundle = try? XCResult.buildDiagnostics(data, root: root) {
            found = XCResult.mergeDiagnostics(log: found, xcresult: fromBundle)
        }
        diagnostics += found
        if r.ok { return (.succeeded, testsUnavailable ? "Scheme has no test action; tests skipped." : nil) }
        if found.contains(where: { $0.severity == .error }) { return (.failed, nil) }
        diagnostics.append(Diagnostic(severity: .error,
            message: "xcodebuild exited with code \(r.status) without a parseable error. See logs/build.log."))
        return (.failed, tailNote(r.output))
    }

    private func runTests() -> (Status, String?) {
        let bundle = resultBundle("test")
        let r = Shell.run(xcodebuild(["test-without-building"], resultBundle: bundle, testing: true),
                          cwd: workDir, logFile: out + "/logs/test.log")
        let parsed = LogParser.parse(r.output, root: root)
        for d in parsed.diagnostics where !diagnostics.contains(d) { diagnostics.append(d) }
        var summary: TestSummary?
        if let data = xcresulttool(["get", "test-results", "summary", "--path", bundle]) {
            summary = try? XCResult.testSummary(data)
        }
        tests = XCResult.merge(summary: summary, logFailures: parsed.testFailures)
        if r.ok {
            if tests == nil { tests = TestSummary(total: 0, passed: 0, failed: 0, skipped: 0, failures: []) }
            return (.succeeded, nil)
        }
        if (tests?.failed ?? 0) > 0 { return (.failed, nil) }
        return (.failed, tailNote(r.output))
    }

    private func runApp() -> (Status, String?) {
        let wait = config.run?.waitSeconds ?? 5
        switch config.resolvedPlatform {
        case .ios: return runOnSimulator(wait: wait)
        case .macos: return runOnMac(wait: wait)
        }
    }

    // MARK: - Running the app

    private func runOnSimulator(wait: Double) -> (Status, String?) {
        guard let bundleId = config.run?.bundleId else { return (.error, "run.bundleId is required on iOS.") }
        guard let sim = simulator else { return (.error, "Launching needs a simulator: omit `destination` or give one with id=.") }
        guard let app = findApp(productsSuffix: "-iphonesimulator") else {
            return (.failed, "No .app with bundle id \(bundleId) under \(derivedData)/Build/Products.")
        }
        let device = sim.runtime.isEmpty ? sim.name : "\(sim.name) (\(sim.runtime))"
        var transcript = ""
        func simctl(_ args: [String]) -> ShellResult {
            let r = Shell.run(["xcrun", "simctl"] + args)
            transcript += "$ xcrun simctl \(args.joined(separator: " "))\n\(r.output)\n"
            return r
        }
        defer { try? Data(transcript.utf8).write(to: URL(fileURLWithPath: out + "/logs/run.log")) }

        _ = simctl(["boot", sim.udid])  // fails harmlessly when already booted
        _ = simctl(["bootstatus", sim.udid, "-b"])
        let install = simctl(["install", sim.udid, app.path])
        guard install.ok else {
            runReport = RunReport(platform: "ios", device: device, bundleId: bundleId, launched: false, waitedSeconds: 0,
                                  crashed: false, note: "Install failed.")
            return (.failed, tailNote(install.output))
        }
        let launchedAt = Date()
        let launch = simctl(["launch", "--terminate-running-process", sim.udid, bundleId])
        guard launch.ok else {
            runReport = RunReport(platform: "ios", device: device, bundleId: bundleId, launched: false, waitedSeconds: 0,
                                  crashed: false, note: "Launch failed.")
            return (.failed, tailNote(launch.output))
        }
        Thread.sleep(forTimeInterval: wait)
        let alive = isAliveOnSimulator(udid: sim.udid, bundleId: bundleId)

        var screenshots: [String] = []
        if config.run?.screenshot ?? true {
            try? FileManager.default.createDirectory(atPath: out + "/screenshots", withIntermediateDirectories: true)
            if simctl(["io", sim.udid, "screenshot", out + "/screenshots/launch.png"]).ok {
                screenshots.append("screenshots/launch.png")
            }
        }
        let logs = Shell.run(["xcrun", "simctl", "spawn", sim.udid, "log", "show", "--style", "compact", "--last", "2m",
                              "--predicate", "process == \"\(app.executable)\""])
        let crashes = collectCrashReports(executable: app.executable, since: launchedAt)
        _ = simctl(["terminate", sim.udid, bundleId])

        let crashed = alive == false || !crashes.isEmpty
        runReport = RunReport(platform: "ios", device: device, bundleId: bundleId, launched: true, aliveAfterWait: alive,
                              waitedSeconds: wait, crashed: crashed, crashReports: crashes, screenshots: screenshots,
                              logTail: LogParser.tail(logs.output, count: 60))
        return crashed ? (.failed, "The app stopped or crashed within \(Int(wait)) s of launch.") : (.succeeded, nil)
    }

    private func runOnMac(wait: Double) -> (Status, String?) {
        guard let app = findApp(productsSuffix: "") else { return (.failed, "No .app found under \(derivedData)/Build/Products.") }
        let logPath = out + "/logs/run.log"
        try? FileManager.default.createDirectory(atPath: out + "/logs", withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: logPath, contents: nil)
        let handle = FileHandle(forWritingAtPath: logPath)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: app.path + "/Contents/MacOS/" + app.executable)
        process.standardOutput = handle
        process.standardError = handle
        let launchedAt = Date()
        do {
            try process.run()
        } catch {
            runReport = RunReport(platform: "macos", bundleId: app.bundleId, launched: false, waitedSeconds: 0, crashed: false,
                                  note: "Launch failed: \(error)")
            return (.failed, "Launch failed: \(error)")
        }
        Thread.sleep(forTimeInterval: wait)
        let alive = process.isRunning
        if alive {
            process.terminate()
            process.waitUntilExit()
        }
        try? handle?.close()
        let crashes = collectCrashReports(executable: app.executable, since: launchedAt)
        let output = (try? String(contentsOfFile: logPath, encoding: .utf8)) ?? ""
        let crashed = !alive || !crashes.isEmpty
        runReport = RunReport(platform: "macos", device: "this Mac", bundleId: app.bundleId, launched: true, aliveAfterWait: alive,
                              waitedSeconds: wait, crashed: crashed, crashReports: crashes,
                              logTail: LogParser.tail(output, count: 60),
                              note: "Screenshots are not captured on macOS; they need Screen Recording permission.")
        return crashed ? (.failed, "The app stopped or crashed within \(Int(wait)) s of launch.") : (.succeeded, nil)
    }

    /// `launchctl list` inside the simulator shows "PID Status Label"; a running app has a numeric PID.
    /// Returns nil when the app is not listed, so an unexpected format never reads as a crash by itself.
    private func isAliveOnSimulator(udid: String, bundleId: String) -> Bool? {
        let r = Shell.run(["xcrun", "simctl", "spawn", udid, "launchctl", "list"], includeStderr: false)
        guard r.ok else { return nil }
        for line in r.output.split(separator: "\n") where line.contains("UIKitApplication:\(bundleId)") {
            let pid = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).first.map(String.init) ?? "-"
            return Int(pid) != nil
        }
        return nil
    }

    private func findApp(productsSuffix: String) -> (path: String, bundleId: String, executable: String)? {
        let fm = FileManager.default
        let products = derivedData + "/Build/Products"
        guard let configs = try? fm.contentsOfDirectory(atPath: products) else { return nil }
        let macOS = productsSuffix.isEmpty
        for configuration in configs.sorted() where macOS ? !configuration.contains("-") : configuration.hasSuffix(productsSuffix) {
            let dir = products + "/" + configuration
            let items = ((try? fm.contentsOfDirectory(atPath: dir)) ?? []).sorted()
            for item in items where item.hasSuffix(".app") && !item.hasSuffix("-Runner.app") {
                let app = dir + "/" + item
                let plistPath = app + (macOS ? "/Contents/Info.plist" : "/Info.plist")
                guard let data = fm.contents(atPath: plistPath),
                      let plist = (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any],
                      let id = plist["CFBundleIdentifier"] as? String,
                      let exe = plist["CFBundleExecutable"] as? String else { continue }
                if let wanted = config.run?.bundleId, wanted != id { continue }
                return (app, id, exe)
            }
        }
        return nil
    }

    private func collectCrashReports(executable: String, since: Date) -> [String] {
        let fm = FileManager.default
        let dir = NSHomeDirectory() + "/Library/Logs/DiagnosticReports"
        guard let items = try? fm.contentsOfDirectory(atPath: dir) else { return [] }
        var found: [String] = []
        for item in items where item.hasPrefix(executable) && (item.hasSuffix(".ips") || item.hasSuffix(".crash")) {
            let path = dir + "/" + item
            guard let attrs = try? fm.attributesOfItem(atPath: path),
                  let modified = attrs[.modificationDate] as? Date,
                  modified >= since.addingTimeInterval(-2) else { continue }
            try? fm.createDirectory(atPath: out + "/crashes", withIntermediateDirectories: true)
            let dest = out + "/crashes/" + item
            try? fm.removeItem(atPath: dest)
            if (try? fm.copyItem(atPath: path, toPath: dest)) != nil { found.append("crashes/" + item) }
        }
        return found.sorted()
    }

    // MARK: - Helpers

    private func xcodebuild(_ actions: [String], resultBundle: String, testing: Bool = false) -> [String] {
        var a = ["xcrun", "xcodebuild"]
        if let workspace = config.workspace {
            a += ["-workspace", workspace]
        } else if let project = config.project {
            a += ["-project", project]
        }
        a += ["-scheme", config.scheme, "-destination", destination, "-derivedDataPath", derivedData,
              "-resultBundlePath", resultBundle]
        if testing, let plan = config.testPlan { a += ["-testPlan", plan] }
        a += actions
        a += ["CODE_SIGNING_ALLOWED=NO", "COMPILER_INDEX_STORE_ENABLE=NO"]
        a += config.buildSettings ?? []
        return a
    }

    /// xcodebuild refuses to overwrite an existing result bundle.
    private func resultBundle(_ name: String) -> String {
        let dir = out + "/xcresult"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let path = dir + "/\(name).xcresult"
        try? FileManager.default.removeItem(atPath: path)
        return path
    }

    private func xcresulttool(_ args: [String]) -> Data? {
        let r = Shell.run(["xcrun", "xcresulttool"] + args, includeStderr: false)
        guard r.ok, !r.output.isEmpty else { return nil }
        return Data(r.output.utf8)
    }

    private func collectEnvironment() {
        if let xcode = Shell.firstLine(["xcrun", "xcodebuild", "-version"]) { environment["xcode"] = xcode }
        if let macOS = Shell.firstLine(["sw_vers", "-productVersion"]) { environment["macos"] = macOS }
        if let runner = env("RUNNER_NAME") { environment["runner"] = runner }
    }

    private func tailNote(_ output: String) -> String {
        let lines = LogParser.tail(output, count: 15).joined(separator: "\n")
        return "Last lines of output:\n```\n\(lines)\n```"
    }

    private func env(_ name: String) -> String? {
        guard let v = ProcessInfo.processInfo.environment[name], !v.isEmpty else { return nil }
        return v
    }

    private func rounded(_ s: Double) -> Double { (s * 10).rounded() / 10 }
}
