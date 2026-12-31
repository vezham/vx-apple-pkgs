import Foundation

public struct WorkspaceInsertion<ID: Hashable>: Equatable {
    public let target: ID
    public let after: Bool
}
/// Hit testing and drag preview offsets for variable-width tabs and multi-selection.
public struct WorkspaceTabStrip<ID: Hashable> {
    let rows: [ID]
    let moving: Set<ID>
    let frames: [ID: CGRect]
    let spacing: CGFloat

    public init(rows: [ID], moving: Set<ID>, frames: [ID: CGRect], spacing: CGFloat) {
        self.rows = rows
        self.moving = moving
        self.frames = frames
        self.spacing = spacing
    }

    public func insertion(at point: CGPoint, frame: CGRect, grabOffset: CGFloat) -> WorkspaceInsertion<ID>? {
        // Include selected slots when measuring the ends. Otherwise even a slight
        // nudge on the first or last tab can collapse a discontiguous selection.
        guard let left = rows.first.flatMap({ frames[$0] }),
              let right = rows.last.flatMap({ frames[$0] }) else { return nil }
        let others = rows.filter { !moving.contains($0) }
        guard let first = others.first, let last = others.last else { return nil }
        // Compare the lifted centre to the near edge of the next slot. Releasing in
        // the unused strip after the last tab also means "move to end".
        let center = point.x - grabOffset + frame.width / 2
        let target: WorkspaceInsertion<ID>
        if point.x >= right.maxX {
            target = WorkspaceInsertion(target: last, after: true)
        } else if point.x <= left.minX {
            target = WorkspaceInsertion(target: first, after: false)
        } else if center > frame.maxX,
                  let next = others.last(where: { id in
                      guard let rect = frames[id] else { return false }
                      return rect.minX > frame.maxX && rect.minX <= center
                  }) {
            target = WorkspaceInsertion(target: next, after: true)
        } else if center < frame.minX,
                  let previous = others.first(where: { id in
                      guard let rect = frames[id] else { return false }
                      return rect.maxX < frame.minX && rect.maxX >= center
                  }) {
            target = WorkspaceInsertion(target: previous, after: false)
        } else { return nil }
        return target
    }

    public func offsets(for target: WorkspaceInsertion<ID>) -> [ID: CGFloat] {
        var result: [ID: CGFloat] = [:]
        guard let first = rows.first, var x = frames[first]?.minX else { return result }
        let gap = moving.reduce(CGFloat.zero) { $0 + (frames[$1]?.width ?? 0) + spacing }
        for row in rows where !moving.contains(row) {
            guard let frame = frames[row] else { return [:] }
            if row == target.target && !target.after { x += gap }
            result[row] = x - frame.minX
            x += frame.width + spacing
            if row == target.target && target.after { x += gap }
        }
        return result
    }
}
