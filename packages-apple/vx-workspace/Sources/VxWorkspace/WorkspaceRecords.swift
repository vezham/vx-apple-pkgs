import Foundation

/// A Space contains ordered collections and documents. The app owns the document
/// format and how to recover an item whose parent was deleted on another device.
public protocol WorkspaceContent: Codable {
    associatedtype Group: Identifiable & Codable where Group.ID == UUID
    associatedtype Document: Identifiable & Codable where Document.ID == UUID
    init()
    var groups: [Group] { get set }
    var documents: [Document] { get set }
    mutating func repairReferences()
}

public extension WorkspaceLibrary where Content: WorkspaceContent {
    /// Encode identity, ordering and content separately. Editing two notes on
    /// two devices must never overwrite the whole library.
    func records() throws -> [String: String] {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var result: [String: String] = [:]
        func put<T: Encodable>(_ key: String, _ value: T) throws {
            guard result[key] == nil else { throw CocoaError(.fileWriteUnknown) }
            result[key] = String(decoding: try encoder.encode(value), as: UTF8.self)
        }
        try put("order", spaces.map(\.id))
        for space in spaces {
            guard let data = data(for: space.id), !data.groups.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            let id = space.id.uuidString
            try put("space/\(id)", space)
            try put("groups/\(id)", data.groups.map(\.id))
            try put("documents/\(id)", data.documents.map(\.id))
            for group in data.groups { try put("group/\(id)/\(group.id)", group) }
            for doc in data.documents { try put("document/\(id)/\(doc.id)", doc) }
        }
        return result
    }

    mutating func apply(records: [String: String]) throws {
        let decoder = JSONDecoder()
        func ordered<T: Identifiable & Decodable>(_ type: T.Type, _ prefix: String, _ order: String) throws -> [T] where T.ID == UUID {
            var map: [UUID: T] = [:]
            for (key, value) in records where key.hasPrefix(prefix) {
                let object = try decoder.decode(type, from: Data(value.utf8))
                guard key == prefix + object.id.uuidString else { throw CocoaError(.fileReadCorruptFile) }
                map[object.id] = object
            }
            let ids = try decoder.decode([UUID].self, from: Data((records[order] ?? "[]").utf8))
            let sorted = ids.compactMap { map.removeValue(forKey: $0) }
            return sorted + map.values.sorted { $0.id.uuidString < $1.id.uuidString }
        }
        let incoming = try ordered(WorkspaceSpace.self, "space/", "order")
        try merge(incoming.map { space in
            var value = data(for: space.id) ?? Content()
            let id = space.id.uuidString
            value.groups = try ordered(Content.Group.self, "group/\(id)/", "groups/\(id)")
            value.documents = try ordered(Content.Document.self, "document/\(id)/", "documents/\(id)")
            guard !value.groups.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            value.repairReferences()
            return (space, value)
        })
    }
}
