import Foundation
import AiguillageCore

// Native Messaging host: 4-byte length (native endian) + JSON, over stdin/stdout.
func readMessage() -> [String: Any]? {
    var len: UInt32 = 0
    guard fread(&len, 4, 1, stdin) == 1, len > 0, len < 1_000_000 else { return nil }
    var buf = [UInt8](repeating: 0, count: Int(len))
    guard fread(&buf, 1, Int(len), stdin) == Int(len) else { return nil }
    return (try? JSONSerialization.jsonObject(with: Data(buf))) as? [String: Any]
}

func send(_ obj: [String: Any]) {
    guard let d = try? JSONSerialization.data(withJSONObject: obj) else { return }
    var len = UInt32(d.count)
    fwrite(&len, 4, 1, stdout)
    d.withUnsafeBytes { _ = fwrite($0.baseAddress, 1, d.count, stdout) }
    fflush(stdout)
}

while let msg = readMessage() {
    let config = Store.load()
    switch msg["type"] as? String {
    case "profiles":
        send(["profiles": Store.loadProfiles().map { ["dir": $0.dir, "name": $0.name, "email": $0.email] }])
    case "route":
        let url = msg["url"] as? String ?? ""
        if config.enabled, let r = Matcher.firstMatch(for: url, rules: config.rules) {
            send(["matched": true, "profile": r.profile])
        } else {
            send(["matched": false])
        }
    case "open":
        if let s = msg["url"] as? String, let u = URL(string: s), u.scheme?.hasPrefix("http") == true,
           let p = msg["profile"] as? String {
            send(["ok": Chrome.open(u, profile: p)])
        } else { send(["ok": false]) }
    default:
        send(["error": "unknown"])
    }
}
