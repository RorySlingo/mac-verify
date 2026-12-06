import Foundation

/// `.macverify.json` in the repository being verified.
public struct Config: Codable, Equatable {
    public enum Platform: String, Codable { case ios, macos }

    /// `.xcodeproj` path, relative to `workingDirectory`.
    public var project: String?
    /// `.xcworkspace` path, relative to `workingDirectory`. Wins over `project`.
    public var workspace: String?
    public var scheme: String
    /// Default `ios`.
    public var platform: Platform?
    /// Full xcodebuild destination. When omitted: the newest iOS runtime's iPhone, or `platform=macOS`.
    public var destination: String?
    /// Preferred simulator name, such as "iPhone 16".
    public var device: String?
    /// Relative to the repository root. Default ".".
    public var workingDirectory: String?
    /// Run `xcodegen generate` in `workingDirectory` first.
    public var xcodegen: Bool?
    /// Default true. Skipped automatically when the scheme has no test action.
    public var test: Bool?
    public var testPlan: String?
    /// Extra `KEY=VALUE` build settings.
    public var buildSettings: [String]?
    /// Launch the app after building. Omit to skip.
    public var run: RunConfig?

    public var resolvedPlatform: Platform { platform ?? .ios }
    public var testsEnabled: Bool { test ?? true }

    public static func load(path: String) throws -> Config {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        return try JSONDecoder().decode(Config.self, from: data)
    }
}

public struct RunConfig: Codable, Equatable {
    /// Required on iOS; on macOS the first app built is used when omitted.
    public var bundleId: String?
    /// How long the app must stay alive after launch. Default 5.
    public var waitSeconds: Double?
    /// Default true. iOS only.
    public var screenshot: Bool?
}
