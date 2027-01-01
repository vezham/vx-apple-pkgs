#if os(macOS)
import XCTest
import VxAgents

final class AgentConfigTests: XCTestCase {
    func testSetupRequiresLocalServerAndPlainArguments() throws {
        let valid = "http://127.0.0.1:41791/mcp"
        for client in AgentClient.allCases {
            XCTAssertTrue(client.setupText(name: "notes", endpoint: "https://example.org", token: "example").isEmpty)
            XCTAssertTrue(client.setupText(name: "notes", endpoint: valid, token: "a\nb").isEmpty)
            XCTAssertTrue(client.setupText(name: "bad name", endpoint: valid, token: "example").isEmpty)
            XCTAssertTrue(client.setupText(name: "notes", endpoint: valid, token: "unit-test").contains(valid))
        }
        let config = AgentClient.cursor.setupText(name: "notes", endpoint: valid, token: "unit-test")
        XCTAssertNoThrow(try JSONSerialization.jsonObject(with: Data(config.utf8)))
    }
}
#endif
