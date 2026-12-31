import Foundation

/// The saved preference for one window. An unknown value falls back to the leading sidebar.
public enum WorkspaceEdge: String, CaseIterable, Codable, Sendable {
    case left, right, top, bottom

    public init(preference: String) { self = Self(rawValue: preference) ?? .left }
    public var isHorizontal: Bool { self == .top || self == .bottom }
}

public struct WorkspaceLayout: Equatable, Sendable {
    public let edge: WorkspaceEdge
    public let docked: Bool
    public let panelOpen: Bool

    public init(edge: WorkspaceEdge, docked: Bool, panelOpen: Bool = false) {
        self.edge = edge
        self.docked = docked
        self.panelOpen = panelOpen
    }

    public var sidebarVisible: Bool { docked && !edge.isHorizontal }
    public var floatingBar: Bool { edge.isHorizontal && !docked }
    public var leadingInset: Bool { edge == .right ? !panelOpen : !sidebarVisible }
    public var trailingInset: Bool { edge == .right ? !sidebarVisible : !panelOpen }
}
