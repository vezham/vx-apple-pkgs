import XCTest
import VxAbout

final class NoticeTests: XCTestCase {
    func testNotices() {
        let entries = VxLicenseNotices.parse("## Notes\n\nA\n### Terms\nB\n## Search\nC\n## Empty")
        XCTAssertEqual(entries.map(\.title), ["Notes", "Search"])
        XCTAssertEqual(entries.first?.text, "A\n### Terms\nB")
    }
}
