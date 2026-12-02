import XCTest
@testable import AiguillageCore

final class MatchingTests: XCTestCase {
    let rules = [Rule(prefix: "www.colonie.fr", profile: "A"),
                 Rule(prefix: "alan.com/admin", profile: "C"),
                 Rule(prefix: "alan.com", profile: "B")]

    func p(_ u: String) -> String { Matcher.profile(for: u, rules: rules, default: "D") }

    func testBasics() {
        XCTAssertEqual(p("https://www.colonie.fr/page?x=1"), "A")
        XCTAssertEqual(p("https://colonie.fr"), "A")
        XCTAssertEqual(p("http://ALAN.com/fr"), "B")
        XCTAssertEqual(p("https://alan.com/admin/users"), "C")
    }
    func testBoundaryAndDefault() {
        XCTAssertEqual(p("https://alan.com.evil.io/"), "D")
        XCTAssertEqual(p("https://mon-alan.com/"), "D")
        XCTAssertEqual(p("https://example.org"), "D")
    }
}
