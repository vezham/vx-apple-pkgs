import XCTest
import VxCommands

final class CommandTests: XCTestCase {
    func testNotes() {
        var registry = CommandRegistry([.init(id: "new", title: "New Note")])
        registry.register(.init(id: "new", title: "New Markdown", keywords: ["note"]))
        XCTAssertEqual(registry.suggestions(for: "note", limit: 5).map { $0.item.title }, ["New Markdown"])
        XCTAssertEqual(Calculator.answer(for: "12*7+3")?.text, "87")
        registry.remove("new")
        XCTAssertTrue(registry.items.isEmpty)
    }
}
