import Foundation

/// The two children of a divider occupy only their parent's rectangle.
public indirect enum WorkspaceSplit: Codable, Equatable, Sendable {
    public enum Axis: String, Codable, Sendable { case sideBySide, stacked }
    public static let maxColumns = 3
    public static let maxRows = 2

    case pane(UUID)
    case divided(Axis, Double, WorkspaceSplit, WorkspaceSplit)

    public var tabs: [UUID] {
        switch self {
        case .pane(let id): [id]
        case let .divided(_, _, a, b): a.tabs + b.tabs
        }
    }

    public func contains(_ id: UUID) -> Bool {
        switch self {
        case .pane(let member): return member == id
        case let .divided(_, _, first, second): return first.contains(id) || second.contains(id)
        }
    }

    public var dimensions: (columns: Int, rows: Int) {
        guard case let .divided(axis, _, a, b) = self else { return (1, 1) }
        let left = a.dimensions, right = b.dimensions
        return axis == .sideBySide
            ? (left.columns + right.columns, max(left.rows, right.rows))
            : (max(left.columns, right.columns), left.rows + right.rows)
    }

    public func replacing(_ id: UUID, with replacement: Self?) -> Self? {
        switch self {
        case .pane(let existing): return existing == id ? replacement : self
        case let .divided(axis, ratio, a, b):
            let left = a.replacing(id, with: replacement)
            let right = b.replacing(id, with: replacement)
            if let left, let right { return .divided(axis, ratio, left, right) }
            return left ?? right
        }
    }

    public func splitting(_ id: UUID, with newID: UUID, on axis: Axis, before: Bool = false) -> Self? {
        guard tabs.contains(id),
              let next = replacing(id, with: .divided(axis, 0.5, .pane(before ? newID : id), .pane(before ? id : newID))) else { return nil }
        let size = next.dimensions
        return size.columns <= Self.maxColumns && size.rows <= Self.maxRows ? next : nil
    }

    /// A node's boundary index is the last leaf in its first child, in display order.
    public func resized(at boundary: Int, by delta: Double) -> Self {
        guard case let .divided(axis, ratio, a, b) = self, delta.isFinite else { return self }
        let count = a.tabs.count
        if boundary == count - 1 {
            return .divided(axis, min(0.85, max(0.15, ratio + delta)), a, b)
        }
        if boundary < count - 1 { return .divided(axis, ratio, a.resized(at: boundary, by: delta), b) }
        return .divided(axis, ratio, a, b.resized(at: boundary - count, by: delta))
    }

    public func equalised() -> Self {
        guard case let .divided(axis, _, a, b) = self else { return self }
        let left = a.dimensions, right = b.dimensions
        let count = axis == .sideBySide ? left.columns : left.rows
        let total = count + (axis == .sideBySide ? right.columns : right.rows)
        return .divided(axis, Double(count) / Double(total), a.equalised(), b.equalised())
    }

    public func reversed() -> Self {
        guard case let .divided(axis, ratio, a, b) = self else { return self }
        return .divided(axis, 1 - ratio, b.reversed(), a.reversed())
    }

    public func swapping(_ first: UUID, _ second: UUID) -> Self {
        switch self {
        case .pane(let id): return .pane(id == first ? second : id == second ? first : id)
        case let .divided(axis, ratio, a, b):
            // When these two tabs share a divider, their sizes travel with them.
            if case .pane = a, case .pane = b, Set(tabs) == [first, second] { return reversed() }
            return .divided(axis, ratio, a.swapping(first, second), b.swapping(first, second))
        }
    }

    public struct DividerPlacement: Identifiable {
        public let id: Int
        public let rect: CGRect
        public let horizontal: Bool
        public let length: CGFloat
        public let ratio: Double
    }

    public struct Placement {
        public fileprivate(set) var panes: [UUID: CGRect] = [:]
        public fileprivate(set) var dividers: [DividerPlacement] = []
    }

    public func placement(in rect: CGRect, gutter: CGFloat) -> Placement {
        var result = Placement()
        func place(_ node: Self, in bounds: CGRect, start: Int) {
            switch node {
            case .pane(let id): result.panes[id] = bounds
            case let .divided(axis, ratio, a, b):
                let horizontal = axis == .sideBySide
                let edge: CGRectEdge = horizontal ? .minXEdge : .minYEdge
                let extent = horizontal ? bounds.width : bounds.height
                let gap = min(extent, max(0, gutter))
                let length = extent - gap
                let (first, rest) = bounds.divided(atDistance: length * ratio, from: edge)
                let (divider, second) = rest.divided(atDistance: gap, from: edge)
                let next = start + a.tabs.count
                result.dividers.append(.init(id: next - 1, rect: divider, horizontal: horizontal,
                                             length: max(1, length), ratio: ratio))
                place(a, in: first, start: start)
                place(b, in: second, start: next)
            }
        }
        place(self, in: rect, start: 0)
        return result
    }
}

/// An insertion into a visible page, with the preview expressed in page-area coordinates.
public struct WorkspaceDrop: Equatable, Sendable {
    public let paneID: UUID
    public let axis: WorkspaceSplit.Axis
    public let before: Bool
    public let preview: CGRect
}

public extension WorkspaceSplit {
    /// Same coordinates for a vertical list and a horizontal strip, with a page-local preview.
    func drop(_ incoming: UUID, at windowPoint: CGPoint, in frame: CGRect, gutter: CGFloat,
              allow: (UUID, Axis) -> Bool = { _, _ in true }) -> WorkspaceDrop? {
        guard frame.contains(windowPoint), !contains(incoming) else { return nil }
        let bounds = CGRect(origin: .zero, size: frame.size)
        let point = CGPoint(x: windowPoint.x - frame.minX, y: windowPoint.y - frame.minY)
        let panes = placement(in: bounds, gutter: gutter).panes
        guard let (id, rect) = panes.first(where: { $0.value.contains(point) }) else { return nil }
        let x = (point.x - rect.minX) / rect.width
        let y = (point.y - rect.minY) / rect.height
        // Reserve the top and bottom quarters for stacked splits. The rest of the page
        // accepts a left/right split, including a drop directly over its content.
        let stacked = min(y, 1 - y) < min(0.25, min(x, 1 - x))
        let preferred: Axis = stacked ? .stacked : .sideBySide
        guard let axis = [preferred, stacked ? .sideBySide : .stacked].first(where: { allow(id, $0) && splitting(id, with: incoming, on: $0) != nil }) else { return nil }
        let horizontal = axis == .sideBySide
        let before = (horizontal ? x : y) < 0.5
        guard let proposed = splitting(id, with: incoming, on: axis, before: before),
              let preview = proposed.placement(in: bounds, gutter: gutter).panes[incoming] else { return nil }
        return WorkspaceDrop(paneID: id, axis: axis, before: before, preview: preview)
    }
}
