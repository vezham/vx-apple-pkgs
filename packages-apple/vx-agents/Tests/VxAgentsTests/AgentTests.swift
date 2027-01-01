#if os(macOS)
import XCTest
@testable import VxAgents

final class AgentTests: XCTestCase {
    func testLocalOriginsAndMalformedRequests() {
        XCTAssertTrue(LocalAgentServer.permits(origin: "http://localhost:8000"))
        XCTAssertFalse(LocalAgentServer.permits(origin: "http://localhost.example.org"))
        XCTAssertFalse(LocalAgentServer.permits(origin: "http://localhost@other.example"))
        XCTAssertNil(HTTPRequest(Data("POST /mcp HTTP/1.1\r\nContent-Length: -1\r\n\r\n".utf8)))
    }
}
#endif
