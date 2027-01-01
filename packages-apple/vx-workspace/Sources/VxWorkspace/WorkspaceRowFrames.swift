import Foundation

public struct WorkspaceRowFrames<ID: Hashable, Owner: Equatable> {
    public init() {}
    private var entries: [ID: (owner: Owner, frame: CGRect)] = [:]
    public var count: Int { entries.count }
    public subscript(id: ID) -> CGRect? { entries[id]?.frame }

    public func hits(at point: CGPoint) -> [ID] {
        entries.compactMap { id, entry in
            entry.frame.insetBy(dx: 0, dy: -1).contains(point) ? id : nil
        }
    }

    public mutating func record(_ frame: CGRect, for id: ID, owner: Owner) {
        entries[id] = (owner, frame)
    }

    public mutating func remove(_ id: ID, owner: Owner) {
        if entries[id]?.owner == owner { entries[id] = nil }
    }
}
