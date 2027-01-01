import XCTest
import VxWorkspace

final class WorkspaceToolTests: XCTestCase {
    struct Tool: Identifiable {
        let id: String
        let name: String
    }

    func testOrderedReplacementAndCommandVisibility() {
        var tools = WorkspaceToolRegistry<Tool>()
        for title in ["Notes", "Search", "Tasks"] { tools.register(Tool(id: title, name: title)) }
        tools.register(Tool(id: "Search", name: "Find text"))
        XCTAssertEqual(tools.items.map(\.name), ["Notes", "Find text", "Tasks"])
        tools.setEnabled("Notes", false)
        tools.setShowsCommands("Tasks", false)
        tools.toggleSidebar("Search")
        XCTAssertEqual(tools.commands(in: tools.items) { [$0.name] }.map(\.command), ["Find text"])
        tools.unregister { $0.id == "Search" }
        XCTAssertTrue(tools.commands(in: tools.items) { [$0.id] }.isEmpty)
        tools.register(Tool(id: "Search", name: "Find"))
        XCTAssertEqual(tools.sidebar, ["Search"])
    }
}
