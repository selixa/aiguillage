import Foundation

public struct Rule: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var prefix: String
    public var profile: String   // Chrome profile folder: "Default", "Profile 1"…
    public init(prefix: String, profile: String) {
        self.prefix = prefix
        self.profile = profile
    }
}

public enum Matcher {
    /// "https://www.Alan.com/Fr/x?y#z" -> "alan.com/fr/x?y"
    public static func normalize(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let r = t.range(of: "://") { t = String(t[r.upperBound...]) }
        if let h = t.firstIndex(of: "#") { t = String(t[..<h]) }
        if t.hasPrefix("www.") { t = String(t.dropFirst(4)) }
        while t.hasSuffix("/") { t.removeLast() }
        return t
    }

    /// The prefix must end on a boundary (end, "/", "?", ":"): "alan.com" does not match "alan.com.evil.io".
    public static func matches(prefix: String, url: String) -> Bool {
        let p = normalize(prefix), u = normalize(url)
        guard !p.isEmpty, u.hasPrefix(p) else { return false }
        let rest = u.dropFirst(p.count)
        guard let c = rest.first else { return true }
        return "/?:".contains(c) || p.hasSuffix("/")
    }

    public static func firstMatch(for url: String, rules: [Rule]) -> Rule? {
        rules.first { matches(prefix: $0.prefix, url: url) }
    }

    /// First matching rule, otherwise the default profile.
    public static func profile(for url: String, rules: [Rule], default def: String) -> String {
        rules.first { matches(prefix: $0.prefix, url: url) }?.profile ?? def
    }
}
