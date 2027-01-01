#if os(macOS)
import XCTest
import VxWorkspace

final class WorkspaceCycleTests: XCTestCase {
    struct Document: Identifiable {
        let id: Int
        var lastEdit: Date { Date(timeIntervalSinceReferenceDate: Double(id)) }
    }
    func testPreviewOriginAndTailTrimming() {
        let notes = [7, 6, 1].map(Document.init)
        let previews = [8, 5, 3].map(Document.init)
        let result = WorkspaceRecentCycle.items(main: notes, previews: previews,
                                               origin: previews.first, selected: 1, limit: 4, date: { $0.lastEdit })
        XCTAssertEqual(result.map(\.id), [8, 7, 6, 1])
        XCTAssertEqual(WorkspaceRecentCycle.next(0, delta: -1, count: 4), 3)
        XCTAssertEqual(WorkspaceRecentCycle.next(3, delta: 1, count: 4), 0)
        XCTAssertEqual(WorkspaceRecentCycle.next(-1, delta: 1, count: 4), 0)
    }
}
#endif
