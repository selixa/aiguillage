import Foundation

public struct ChromeProfile: Identifiable, Hashable, Codable {
    public var id: String { dir }
    public let dir: String
    public let name: String
    public let email: String
    public init(dir: String, name: String, email: String) { self.dir = dir; self.name = name; self.email = email }
    public var label: String { email.isEmpty ? name : "\(name) (\(email))" }
}

public enum Chrome {
    public static let bundleID = "com.google.Chrome"

    public static var localState: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Google/Chrome/Local State")
    }

    /// Returns nil if the file is unreadable (macOS permissions, Chrome missing…); reason in `msg`.
    public static func profiles(error msg: inout String?) -> [ChromeProfile]? {
        msg = nil
        let d: Data
        do { d = try Data(contentsOf: localState) } catch {
            let ns = error as NSError
            msg = ns.code == 257 || ns.code == 1 ? "Access to the Chrome folder denied" : "Chrome not found"
            return nil
        }
        guard let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let cache = (j["profile"] as? [String: Any])?["info_cache"] as? [String: [String: Any]]
        else { msg = "Unreadable Local State file"; return nil }
        return cache.map {
            ChromeProfile(dir: $0.key, name: $0.value["name"] as? String ?? $0.key,
                          email: $0.value["user_name"] as? String ?? "")
        }.sorted { $0.dir.localizedStandardCompare($1.dir) == .orderedAscending }
    }

    /// Targets Chrome explicitly by bundle id (never "default browser", so no loop).
    @discardableResult
    public static func open(_ url: URL, profile: String) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-n", "-b", bundleID, "--args", "--profile-directory=\(profile)", url.absoluteString]
        do { try p.run(); return true } catch { return false }
    }
}

// MARK: - Bridge with the extension (Native Messaging)
extension Chrome {
    /// Allowed extension IDs: the unpacked build (fixed by the manifest `key`) and, once published,
    /// the ID assigned by the Chrome Web Store. Add the store ID here after the first upload.
    public static let extensionIDs = [
        "ganopcbcbbpioajbcdngdenmgghocjoc",  // unpacked build
        "homopjnnngpcphnkljcjnnpokmokdjim",  // Chrome Web Store
    ]
    public static let hostName = "app.aiguillage.host"

    static var nativeHostsDir: URL {
        localState.deletingLastPathComponent().appendingPathComponent("NativeMessagingHosts")
    }

    /// Writes the manifest that lets the extension launch AiguillageHost. True on success.
    @discardableResult
    public static func installNativeHost(hostPath: String) -> Bool {
        let manifest: [String: Any] = [
            "name": hostName,
            "description": "Aiguillage",
            "path": hostPath,
            "type": "stdio",
            "allowed_origins": extensionIDs.map { "chrome-extension://\($0)/" },
        ]
        do {
            try FileManager.default.createDirectory(at: nativeHostsDir, withIntermediateDirectories: true)
            let d = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted])
            try d.write(to: nativeHostsDir.appendingPathComponent("\(hostName).json"), options: .atomic)
            return true
        } catch { return false }
    }
}
