import Foundation

public struct Config: Codable, Equatable {
    public var rules: [Rule] = []
    public var defaultProfile: String = "Default"
    public var enabled: Bool = true
    public init() {}
}

public enum Store {
    public static var url: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("Aiguillage", isDirectory: true)
        let file = dir.appendingPathComponent("config.json")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // One-time migration from the app's former name (UrlRouter).
        let old = support.appendingPathComponent("UrlRouter/config.json")
        if !FileManager.default.fileExists(atPath: file.path), FileManager.default.fileExists(atPath: old.path) {
            try? FileManager.default.copyItem(at: old, to: file)
        }
        return file
    }
    public static var profilesURL: URL { url.deletingLastPathComponent().appendingPathComponent("profiles.json") }
    /// Profile cache: the native host (launched by Chrome) reads it without touching the Chrome folder.
    public static func saveProfiles(_ p: [ChromeProfile]) { try? JSONEncoder().encode(p).write(to: profilesURL, options: .atomic) }
    public static func loadProfiles() -> [ChromeProfile] {
        (try? JSONDecoder().decode([ChromeProfile].self, from: Data(contentsOf: profilesURL))) ?? []
    }
    public static func load() -> Config {
        guard let d = try? Data(contentsOf: url),
              let c = try? JSONDecoder().decode(Config.self, from: d) else { return Config() }
        return c
    }
    public static func save(_ c: Config) {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? e.encode(c).write(to: url, options: .atomic)
    }
}
