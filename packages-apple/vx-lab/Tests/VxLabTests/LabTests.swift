#if os(macOS) && DEBUG
import AppKit
import Testing
@testable import VxLab

@Test @MainActor func inputModifiersAreCombined() {
    #expect(LabInput.flags(["cmd", "shift", "option", "ctrl"]) == [.command, .shift, .option, .control])
    #expect(LabInput.flags([]).isEmpty)
}


@Test func parsePartialAndCompleteRequests() throws {
    let head = "POST /find?text=New%20Note HTTP/1.1\r\nHost: 127.0.0.1:47930\r\nContent-Length: 2\r\n\r\n"
    let partial = try LabHTTPServer.Request.parse(Data((head + "{").utf8))
    #expect(partial == nil)
    let request = try #require(try LabHTTPServer.Request.parse(Data((head + "{}").utf8)))
    #expect(request.query["text"] == "New Note")
    #expect(request.path == "/find")
    #expect(request.body == Data("{}".utf8))
    #expect(request.allowsControl(port: 47930))
    #expect(!request.allowsControl(port: 47931))
}

@Test func controlsAreSeparateFromWebFixtures() throws {
    for origin in ["http://localhost:47940", "https://example.org", "null"] {
        let line = "GET /state HTTP/1.1\r\nHost: localhost:47930\r\nOrigin: \(origin)\r\n\r\n"
        let request = try #require(try LabHTTPServer.Request.parse(Data(line.utf8)))
        #expect(!request.allowsControl(port: 47930))
    }
}

@Test func malformedBodiesAreRejected() {
    for length in ["-1", "abc", "99999999", "0\r\nContent-Length: 4"] {
        let line = "POST /click HTTP/1.1\r\nContent-Length: \(length)\r\n\r\n"
        #expect(throws: LabHTTPServer.Request.Invalid.self) {
            _ = try LabHTTPServer.Request.parse(Data(line.utf8))
        }
    }
}
#endif
