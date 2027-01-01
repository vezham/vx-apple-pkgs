#if os(macOS)
import XCTest
import VxLab

final class ScenarioTests: XCTestCase {
    @MainActor func testPreservesStepOrderAndCancellation() async {
        let results = await LabScenarios.run([2, 1, 3], delay: 0) { $0 * 2 }
        XCTAssertEqual(results, [4, 2, 6])
        let task = Task { @MainActor in await LabScenarios.run([1], delay: 10) { $0 } }
        task.cancel()
        let cancelled = await task.value
        XCTAssertTrue(cancelled.isEmpty)
    }
}
#endif
