import Foundation

/// Chooses a simulator from `xcrun simctl list devices available --json`.
public enum SimulatorPicker {
    struct List: Decodable {
        var devices: [String: [Device]]
    }

    struct Device: Decodable {
        var udid: String
        var name: String
        var isAvailable: Bool?
    }

    public struct Picked: Equatable {
        public var udid: String
        public var name: String
        /// Such as "iOS 18.2".
        public var runtime: String

        public init(udid: String, name: String, runtime: String) {
            self.udid = udid
            self.name = name
            self.runtime = runtime
        }
    }

    /// The preferred device on the newest iOS runtime that has it, else the first iPhone on the newest runtime.
    public static func pick(json: Data, preferredName: String?) throws -> Picked? {
        let list = try JSONDecoder().decode(List.self, from: json)
        let runtimes = list.devices.keys
            .compactMap { key -> (key: String, version: [Int])? in
                guard let v = iOSVersion(key) else { return nil }
                return (key, v)
            }
            .sorted { $0.version.lexicographicallyPrecedes($1.version) }
            .reversed()

        func devices(_ key: String) -> [Device] {
            (list.devices[key] ?? []).filter { $0.isAvailable ?? true }
        }
        func label(_ version: [Int]) -> String { "iOS " + version.map(String.init).joined(separator: ".") }

        if let preferred = preferredName {
            for r in runtimes {
                if let d = devices(r.key).first(where: { $0.name == preferred }) {
                    return Picked(udid: d.udid, name: d.name, runtime: label(r.version))
                }
            }
        }
        for r in runtimes {
            if let d = devices(r.key).first(where: { $0.name.hasPrefix("iPhone") }) {
                return Picked(udid: d.udid, name: d.name, runtime: label(r.version))
            }
        }
        return nil
    }

    /// "com.apple.CoreSimulator.SimRuntime.iOS-18-2" -> [18, 2]
    static func iOSVersion(_ key: String) -> [Int]? {
        guard let range = key.range(of: "SimRuntime.iOS-") else { return nil }
        let parts = key[range.upperBound...].split(separator: "-").compactMap { Int($0) }
        return parts.isEmpty ? nil : parts
    }
}
