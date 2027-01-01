import XCTest
import VxWorkspace

final class WorkspaceDragTests: XCTestCase {
    func testEdgeAndStalePaneGeometry() {
        let frame = CGRect(x: 0, y: 0, width: 200, height: 300)
        XCTAssertLessThan(WorkspaceDrag.verticalSpeed(at: .init(x: 12, y: 5), in: frame), 0)
        XCTAssertEqual(WorkspaceDrag.verticalSpeed(at: .init(x: 12, y: 90), in: frame), 0)
        XCTAssertEqual(WorkspaceDrag.fractions([0.3], count: 2), [0.5, 0.5])
        XCTAssertEqual(WorkspaceDrag.fractions([.nan, 1], count: 2), [0.5, 0.5])
        XCTAssertEqual(WorkspaceDrag.fractions([3, 1], count: 2), [0.75, 0.25])
    }
}
