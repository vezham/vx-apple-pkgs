import XCTest
import VxOnboarding

final class SetupTests: XCTestCase {
    func testResume() {
        let progress = SetupProgress(steps: ["intro", "import", "end"], resume: "import")
        XCTAssertEqual(progress.step(offset: -1), "intro")
        XCTAssertEqual(progress.step(offset: 1), "end")
        XCTAssertNil(SetupProgress(steps: [String](), resume: "x").selected)
    }
}
