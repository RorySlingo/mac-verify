import Foundation

/// Markdown for humans (GitHub job summary) and agents (summary.md).
public enum SummaryRenderer {
    public static func markdown(_ r: VerifyResult, maxItems: Int = 30) -> String {
        var md: [String] = []
        md.append("## macverify: \(r.status.rawValue.uppercased())")
        var meta: [String] = []
        if let c = r.commit { meta.append("Commit `\(String(c.prefix(10)))`") }
        if let b = r.branch { meta.append("branch `\(b)`") }
        meta.append("\(seconds(r.durationSeconds)) total")
        md.append(meta.joined(separator: ", "))
        md.append("")

        md.append("| Step | Result | Time |")
        md.append("|---|---|---|")
        for s in r.steps {
            md.append("| \(s.name) | \(s.status.rawValue) | \(seconds(s.durationSeconds)) |")
        }
        let notes = r.steps.filter { $0.note != nil && $0.status != .succeeded }
        for s in notes {
            md.append("")
            md.append("**\(s.name):** \(s.note ?? "")")
        }

        list(&md, "Errors", r.errors, maxItems)
        list(&md, "Warnings", r.warnings, maxItems)

        if let t = r.tests {
            md.append("")
            md.append("### Tests: \(t.passed) passed, \(t.failed) failed, \(t.skipped) skipped")
            for f in t.failures.prefix(maxItems) {
                var loc = ""
                if let file = f.file { loc = " at `\(file)\(f.line.map { ":\($0)" } ?? "")`" }
                md.append("- `\(f.test)`\(loc): \(oneLine(f.message))")
            }
            if t.failures.count > maxItems { md.append("- and \(t.failures.count - maxItems) more in result.json") }
        }

        if let run = r.run {
            md.append("")
            md.append("### Run")
            var line = run.launched ? "Launched" : "Did not launch"
            if let b = run.bundleId { line += " `\(b)`" }
            if let d = run.device { line += " on \(d)" }
            line += "."
            if let alive = run.aliveAfterWait {
                line += alive ? " Still running after \(seconds(run.waitedSeconds))." : " Not running after \(seconds(run.waitedSeconds))."
            }
            line += run.crashed ? " **Crashed.**" : " No crash detected."
            md.append(line)
            if let note = run.note { md.append(note) }
            if !run.screenshots.isEmpty { md.append("Screenshots: " + run.screenshots.map { "`\($0)`" }.joined(separator: ", ")) }
            if !run.crashReports.isEmpty { md.append("Crash reports: " + run.crashReports.map { "`\($0)`" }.joined(separator: ", ")) }
        }
        return md.joined(separator: "\n") + "\n"
    }

    private static func list(_ md: inout [String], _ title: String, _ items: [Diagnostic], _ max: Int) {
        guard !items.isEmpty else { return }
        md.append("")
        md.append("### \(title) (\(items.count))")
        for d in items.prefix(max) {
            let loc = d.location.map { "`\($0)` " } ?? ""
            md.append("- \(loc)\(oneLine(d.message))")
        }
        if items.count > max { md.append("- and \(items.count - max) more in result.json") }
    }

    static func oneLine(_ s: String) -> String {
        s.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
    }

    static func seconds(_ s: Double) -> String {
        if s < 60 { return String(format: "%.0f s", s) }
        return String(format: "%ldm %02lds", Int(s) / 60, Int(s) % 60)
    }
}
