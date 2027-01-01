import XCTest
import VxOnboarding

final class CategoryTests: XCTestCase {
    func testChildrenRequireParent() {
        var selection: Set<String> = ["unrelated"]
        for key in ["pages", "folders", "workspace"] {
            ImportCategories.toggle(key, in: &selection, parent: "workspace", children: ["pages", "folders"])
            if key == "pages" { XCTAssertTrue(selection.contains("workspace")) }
        }
        XCTAssertEqual(selection, ["unrelated"])
    }
}
