import XCTest
import VxSync

final class MergeOrderTests: XCTestCase {
    enum Example: SyncSchema { static let namespace = "notes" }
    func testTieBreakAndRecreate() {
        let left = SyncEntry(value: "a", timestamp: 20, deviceID: "a")
        let right = SyncEntry(value: "b", timestamp: 20, deviceID: "b")
        let deletion = SyncEntry(value: nil, timestamp: 20, deviceID: "b")
        let maps = [["page": left], ["page": right], ["page": deletion]]
        XCTAssertEqual(SyncMerge<Example>.merge(maps), SyncMerge<Example>.merge(maps.reversed()))
        XCTAssertEqual(SyncMerge<Example>.merge(maps)["page"], deletion)
        var recreated = SyncEntry(value: "new", timestamp: 5, deviceID: "a")
        recreated.revision = 1
        XCTAssertTrue(SyncMerge<Example>.wins(recreated, over: deletion))
    }
}
