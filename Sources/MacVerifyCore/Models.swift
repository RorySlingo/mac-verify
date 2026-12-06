import Foundation

/// Overall outcome. `error` means the verifier itself could not do its job
/// (no simulator, bad config), as opposed to the code under test failing.
public enum Status: String, Codable, Sendable {
    case succeeded, failed, error
}

public enum Severity: String, Codable, Sendable {
    case error, warning
}

public struct Diagnostic: Codable, Hashable, Sendable {
    public var severity: Severity
    /// Path relative to the repository root when it is inside the repository.
    public var file: String?
    /// 1-based.
    public var line: Int?
    /// 1-based.
    public var column: Int?
    public var message: String
    public var target: String?

    public init(severity: Severity, file: String? = nil, line: Int? = nil, column: Int? = nil, message: String, target: String? = nil) {
        self.severity = severity
        self.file = file
        self.line = line
        self.column = column
        self.message = message
        self.target = target
    }

    public var location: String? {
        guard let file = file else { return nil }
        var s = file
        if let line = line {
            s += ":\(line)"
            if let column = column { s += ":\(column)" }
        }
        return s
    }
}

public struct TestFailure: Codable, Hashable, Sendable {
    /// "SuiteName/testMethod" or "SuiteName/testMethod()".
    public var test: String
    public var target: String?
    public var file: String?
    public var line: Int?
    public var message: String

    public init(test: String, target: String? = nil, file: String? = nil, line: Int? = nil, message: String) {
        self.test = test
        self.target = target
        self.file = file
        self.line = line
        self.message = message
    }
}

public struct TestSummary: Codable, Equatable, Sendable {
    public var total: Int
    public var passed: Int
    public var failed: Int
    public var skipped: Int
    public var failures: [TestFailure]

    public init(total: Int, passed: Int, failed: Int, skipped: Int, failures: [TestFailure]) {
        self.total = total
        self.passed = passed
        self.failed = failed
        self.skipped = skipped
        self.failures = failures
    }
}

public struct RunReport: Codable, Equatable, Sendable {
    public var platform: String
    public var device: String?
    public var bundleId: String?
    public var launched: Bool
    /// nil when the verifier could not tell.
    public var aliveAfterWait: Bool?
    public var waitedSeconds: Double
    public var crashed: Bool
    /// Paths relative to the output directory.
    public var crashReports: [String]
    /// Paths relative to the output directory.
    public var screenshots: [String]
    public var logTail: [String]
    public var note: String?

    public init(platform: String, device: String? = nil, bundleId: String? = nil, launched: Bool, aliveAfterWait: Bool? = nil,
                waitedSeconds: Double, crashed: Bool, crashReports: [String] = [], screenshots: [String] = [],
                logTail: [String] = [], note: String? = nil) {
        self.platform = platform
        self.device = device
        self.bundleId = bundleId
        self.launched = launched
        self.aliveAfterWait = aliveAfterWait
        self.waitedSeconds = waitedSeconds
        self.crashed = crashed
        self.crashReports = crashReports
        self.screenshots = screenshots
        self.logTail = logTail
        self.note = note
    }
}

public struct Step: Codable, Equatable, Sendable {
    public var name: String
    public var status: Status
    public var durationSeconds: Double
    /// Path relative to the output directory.
    public var log: String?
    public var note: String?

    public init(name: String, status: Status, durationSeconds: Double, log: String? = nil, note: String? = nil) {
        self.name = name
        self.status = status
        self.durationSeconds = durationSeconds
        self.log = log
        self.note = note
    }
}

/// The contents of result.json. Agents read this file; keep changes additive and bump `schema` otherwise.
public struct VerifyResult: Codable, Equatable, Sendable {
    public var schema: Int
    public var status: Status
    public var commit: String?
    public var branch: String?
    public var startedAt: String
    public var durationSeconds: Double
    public var steps: [Step]
    public var diagnostics: [Diagnostic]
    public var tests: TestSummary?
    public var run: RunReport?
    public var environment: [String: String]

    public init(status: Status, commit: String?, branch: String?, startedAt: String, durationSeconds: Double,
                steps: [Step], diagnostics: [Diagnostic], tests: TestSummary?, run: RunReport?, environment: [String: String]) {
        self.schema = 1
        self.status = status
        self.commit = commit
        self.branch = branch
        self.startedAt = startedAt
        self.durationSeconds = durationSeconds
        self.steps = steps
        self.diagnostics = diagnostics
        self.tests = tests
        self.run = run
        self.environment = environment
    }

    public var errors: [Diagnostic] { diagnostics.filter { $0.severity == .error } }
    public var warnings: [Diagnostic] { diagnostics.filter { $0.severity == .warning } }

    /// The worst status among the steps.
    public static func overallStatus(of steps: [Step]) -> Status {
        if steps.contains(where: { $0.status == .error }) { return .error }
        if steps.contains(where: { $0.status == .failed }) { return .failed }
        return .succeeded
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
