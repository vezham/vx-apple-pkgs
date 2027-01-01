import XCTest
import VxSync

final class SyncTests: XCTestCase {
    enum Notes: SyncSchema { static let namespace = "notes" }
    enum Tasks: SyncSchema { static let namespace = "tasks" }

    func testAppNamespacesIsolateTheSameScopeAndDevices() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let mac = UUID(), phone = UUID()
        let notes = ["theme": "blue", "font": "mono"]
        let tasks = ["theme": "green", "sort": "date"]
        try SyncFolderTransport<Notes>.synchronize(in: folder, scope: "settings", deviceID: mac, current: notes)
        try SyncFolderTransport<Tasks>.synchronize(in: folder, scope: "settings", deviceID: mac, current: tasks)

        let receivedNotes = try SyncFolderTransport<Notes>.synchronize(
            in: folder, scope: "settings", deviceID: phone, current: [:])
        XCTAssertEqual(receivedNotes, notes)
        try SyncFolderTransport<Notes>.synchronize(in: folder, scope: "settings", deviceID: phone, current: [:])
        let receivedTasks = try SyncFolderTransport<Tasks>.synchronize(
            in: folder, scope: "settings", deviceID: phone, current: [:])
        XCTAssertEqual(receivedTasks, tasks)
    }

    func testFolderRoundTrip() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let first = UUID(), second = UUID()
        let state = ["theme": "blue"]
        try SyncFolderTransport<Notes>.synchronize(in: dir, scope: "settings", deviceID: first, current: state)
        let received = try SyncFolderTransport<Notes>.synchronize(in: dir, scope: "settings", deviceID: second, current: [:])
        XCTAssertEqual(received, state)
        try SyncFolderTransport<Notes>.synchronize(in: dir, scope: "settings", deviceID: first, current: [:])
        let tombstone = try SyncFolderTransport<Notes>.synchronize(in: dir, scope: "settings", deviceID: second, current: state)
        XCTAssertTrue(tombstone.isEmpty)
    }
}
