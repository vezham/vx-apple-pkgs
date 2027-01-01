#if os(macOS)
import XCTest
import VxAgents

final class EventTests: XCTestCase {
    struct Event: AgentEvent {
        let id: Int
        let caller: String
        var at: Date { Date(timeIntervalSince1970: Double(id)) }
    }
    func testSplitByCallerAndIdleTime() {
        let events = [Event(id: 500, caller: "Notes"), Event(id: 380, caller: "Notes"),
                      Event(id: 120, caller: "Notes"), Event(id: 110, caller: "Lab")]
        let runs = AgentSession.runs(events)
        XCTAssertEqual(runs.map(\.id), [500, 120, 110])
        XCTAssertEqual(runs.first?.entries.count, 2)
    }
}
#endif
