import Foundation
import MacVerifyCore

let usage = """
usage: macverify <command> [options]

commands:
  all          build, test and launch the app, as configured
  build        build only
  test         build and run tests
  run          build and launch the app
  parse-log    <file>         print diagnostics parsed from an xcodebuild log as JSON
  summarize    <result.json>  print the Markdown summary of a result

options:
  --config PATH   config file, default .macverify.json (relative to --root)
  --out DIR       output directory, default macverify-out (relative to --root)
  --root DIR      repository root, default the current directory

outputs in --out: result.json, summary.md, status, logs/, screenshots/, crashes/, xcresult/
exit status: 0 succeeded, 1 failed, 2 verifier error, 64 usage error
"""

var args = Array(CommandLine.arguments.dropFirst())

func takeOption(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    let value = args[i + 1]
    args.removeSubrange(i...(i + 1))
    return value
}

func absolute(_ path: String, base: String) -> String {
    if path.hasPrefix("/") { return path }
    return URL(fileURLWithPath: base).appendingPathComponent(path).standardizedFileURL.path
}

func exitCode(_ status: Status) -> Int32 {
    switch status {
    case .succeeded: return 0
    case .failed: return 1
    case .error: return 2
    }
}

guard let command = args.first, !["-h", "--help", "help"].contains(command) else {
    print(usage)
    exit(args.isEmpty ? 64 : 0)
}
args.removeFirst()

let cwd = FileManager.default.currentDirectoryPath
let root = absolute(takeOption("--root") ?? ".", base: cwd)
let configPath = absolute(takeOption("--config") ?? ".macverify.json", base: root)
let outDir = absolute(takeOption("--out") ?? "macverify-out", base: root)

struct ParsedLog: Encodable {
    var diagnostics: [Diagnostic]
    var testFailures: [TestFailure]
}

switch command {
case "parse-log":
    guard let file = args.first, let text = try? String(contentsOfFile: absolute(file, base: cwd), encoding: .utf8) else {
        print(usage)
        exit(64)
    }
    let parsed = LogParser.parse(text, root: root)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    let data = (try? encoder.encode(ParsedLog(diagnostics: parsed.diagnostics, testFailures: parsed.testFailures))) ?? Data()
    print(String(decoding: data, as: UTF8.self))
    exit(parsed.diagnostics.contains { $0.severity == .error } || !parsed.testFailures.isEmpty ? 1 : 0)

case "summarize":
    guard let file = args.first,
          let data = FileManager.default.contents(atPath: absolute(file, base: cwd)),
          let result = try? JSONDecoder().decode(VerifyResult.self, from: data) else {
        print(usage)
        exit(64)
    }
    print(SummaryRenderer.markdown(result), terminator: "")
    exit(exitCode(result.status))

case "all", "build", "test", "run":
    let config: Config
    do {
        config = try Config.load(path: configPath)
    } catch {
        say("cannot read \(configPath): \(error)")
        exit(2)
    }
    var options = Options()
    options.test = command == "all" || command == "test"
    options.runApp = command == "all" || command == "run"

    let result = Verifier(config: config, root: root, out: outDir).verify(options)

    let fm = FileManager.default
    try? fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)
    if let data = try? result.encoded() {
        fm.createFile(atPath: outDir + "/result.json", contents: data)
    }
    let markdown = SummaryRenderer.markdown(result)
    fm.createFile(atPath: outDir + "/summary.md", contents: Data(markdown.utf8))
    fm.createFile(atPath: outDir + "/status", contents: Data((result.status.rawValue + "\n").utf8))
    print(markdown, terminator: "")
    exit(exitCode(result.status))

default:
    print(usage)
    exit(64)
}
