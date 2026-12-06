import Foundation

struct ShellResult {
    var status: Int32
    var output: String
    var duration: Double

    var ok: Bool { status == 0 }
}

enum Shell {
    /// Runs a command through /usr/bin/env, capturing output. When `logFile` is set, the full
    /// output is written there too. With `includeStderr: false`, stderr is discarded so the
    /// output can be parsed as JSON.
    @discardableResult
    static func run(_ args: [String], cwd: String? = nil, logFile: String? = nil, includeStderr: Bool = true) -> ShellResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = args
        if let cwd = cwd { process.currentDirectoryURL = URL(fileURLWithPath: cwd) }
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = includeStderr ? pipe : FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice

        let start = Date()
        do {
            try process.run()
        } catch {
            return ShellResult(status: 127, output: "could not start \(args.first ?? "command"): \(error)", duration: 0)
        }
        var data = Data()
        let handle = pipe.fileHandleForReading
        while true {
            let chunk = handle.availableData
            if chunk.isEmpty { break }
            data.append(chunk)
        }
        process.waitUntilExit()

        if let logFile = logFile {
            let dir = (logFile as NSString).deletingLastPathComponent
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? data.write(to: URL(fileURLWithPath: logFile))
        }
        return ShellResult(status: process.terminationStatus, output: String(decoding: data, as: UTF8.self),
                           duration: Date().timeIntervalSince(start))
    }

    /// First line of a command's output, or nil.
    static func firstLine(_ args: [String]) -> String? {
        let r = run(args, includeStderr: false)
        guard r.ok else { return nil }
        return r.output.split(separator: "\n").first.map { String($0).trimmingCharacters(in: .whitespaces) }
    }
}

func say(_ message: String) {
    FileHandle.standardError.write(Data("macverify: \(message)\n".utf8))
}
