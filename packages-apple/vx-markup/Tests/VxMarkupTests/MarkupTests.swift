import XCTest
import VxMarkup
final class MarkupTests: XCTestCase {
    func testRegion() {
        XCTAssertEqual(AnnotationGeometry.box(from: .init(x: 20, y: 30), to: .zero, square: false),
                       CGRect(x: 0, y: 0, width: 20, height: 30))
        XCTAssertFalse(AnnotationDocument().canUndo)
    }
}
