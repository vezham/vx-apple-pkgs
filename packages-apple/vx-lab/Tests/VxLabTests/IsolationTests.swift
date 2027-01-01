#if os(macOS)
import XCTest
import VxLab

final class IsolationTests: XCTestCase {
    func testNoProductionReset() {
        XCTAssertNil(LabProfile(identifier: "test.notes", runningBundle: "test.notes"))
        XCTAssertNil(LabProfile(identifier: "test.notes.lab", runningBundle: "test.notes"))
        XCTAssertNotNil(LabProfile(identifier: "test.notes.lab", runningBundle: "test.notes.lab"))
    }
}
#endif
