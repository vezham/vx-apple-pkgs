import Foundation
import SwiftUI

/// Space identities survive renames, reordering and transport between devices.
public struct WorkspaceSpace: Codable, Equatable, Identifiable, Sendable, WorkspaceCollection {
    public let id: UUID
    public var name: String
    public var icon: String
    public var color: Int
    public var appearance: String

    public static let palette: [Color] = [.blue, .purple, .orange, .green, .pink, .teal, .red, .indigo, .brown, .yellow]
    public var tint: Color { Self.palette.indices.contains(color) ? Self.palette[color] : .accentColor }

    public init(id: UUID = UUID(), name: String, icon: String = "circle.fill", color: Int = 0,
                appearance: String = "") {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
        self.appearance = appearance
    }
}

/// The active Space, splits and focused pane belong to the device. Hosts serialize
/// the content of each Space as individual records when syncing.
public struct WorkspaceLibrary<Content: Codable>: Codable {
    public private(set) var spaces: [WorkspaceSpace]
    public private(set) var selected: UUID
    private var content: [UUID: Content]
    private var splits: [UUID: WorkspaceSplit] = [:]
    private var focus: [UUID: UUID] = [:]

    public init(space: WorkspaceSpace, content: Content) {
        spaces = [space]
        selected = space.id
        self.content = [space.id: content]
    }

    public var isValid: Bool {
        let ids = Set(spaces.map(\.id))
        return ids.contains(selected) && spaces.count == ids.count && ids == Set(content.keys)
    }

    public var active: WorkspaceSpace { spaces.first { $0.id == selected } ?? spaces[0] }
    public var value: Content {
        get { content[selected]! }
        set { content[selected] = newValue }
    }
    public var split: WorkspaceSplit? {
        get { splits[selected] }
        set { splits[selected] = newValue }
    }
    public var focusedPane: UUID? {
        get { focus[selected] }
        set { focus[selected] = newValue }
    }

    public func data(for id: UUID) -> Content? { content[id] }

    public mutating func select(_ id: UUID) {
        if content[id] != nil { selected = id }
    }

    public mutating func add(_ space: WorkspaceSpace, content value: Content) {
        guard content[space.id] == nil else { return }
        spaces.append(space)
        content[space.id] = value
        selected = space.id
    }

    public mutating func update(_ space: WorkspaceSpace) {
        guard let i = spaces.firstIndex(where: { $0.id == space.id }) else { return }
        spaces[i] = space
    }

    public mutating func move(_ offsets: IndexSet, to index: Int) {
        guard (0...spaces.count).contains(index), offsets.allSatisfy(spaces.indices.contains) else { return }
        spaces.move(fromOffsets: offsets, toOffset: index)
    }

    public mutating func remove(_ id: UUID) {
        guard spaces.count > 1, let i = spaces.firstIndex(where: { $0.id == id }) else { return }
        spaces.remove(at: i)
        content[id] = nil
        splits[id] = nil
        focus[id] = nil
        if selected == id { selected = spaces[min(i, spaces.count - 1)].id }
    }

    public mutating func merge(_ incoming: [(WorkspaceSpace, Content)]) throws {
        let ids = Set(incoming.map { $0.0.id })
        guard !incoming.isEmpty, ids.count == incoming.count else { throw CocoaError(.fileReadCorruptFile) }
        spaces = incoming.map { $0.0 }
        content = Dictionary(uniqueKeysWithValues: incoming.map { ($0.0.id, $0.1) })
        splits = splits.filter { ids.contains($0.key) }
        focus = focus.filter { ids.contains($0.key) }
        if !ids.contains(selected) { selected = spaces[0].id }
    }
}
