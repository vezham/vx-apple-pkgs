import XCTest
import VxCanvas

final class CanvasTests: XCTestCase {
    func testBoard() throws {
        var card = CanvasCard(kind: .drawing, x: 15, y: 5, title: "Sketch", strokes: [[.init(x: 1, y: 2)]])
        card.width = 1
        XCTAssertEqual(card.cardWidth, 180)
        let board = CanvasBoard(name: "Notes", cards: [card])
        XCTAssertEqual(try JSONDecoder().decode(CanvasBoard.self, from: JSONEncoder().encode(board)), board)
    }
}
