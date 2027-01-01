import XCTest
import VxMarkup

final class MarkupEditTests: XCTestCase {
    func testUndoAndRedoAfterMove() {
        var document = AnnotationDocument()
        let initial = Annotation(shape: .rectangle(CGRect(x: 2, y: 3, width: 10, height: 8)), lineWidth: 2)
        document.add(initial)
        let moved = initial.moved(by: CGVector(dx: 12, dy: 7))
        document.replace(moved)
        XCTAssertEqual(document.annotations, [moved])
        document.undo()
        XCTAssertEqual(document.annotations, [initial])
        document.redo()
        XCTAssertEqual(document.annotations, [moved])
        document.undo()
        document.remove(initial.id)
        document.redo()
        XCTAssertTrue(document.annotations.isEmpty)
    }
}
