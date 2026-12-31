import Testing
import VxWorkspace

@Test func placementAndInsets() {
    #expect(WorkspaceEdge(preference: "unknown") == .left)
    for edge in WorkspaceEdge.allCases {
        for docked in [true, false] {
            for panel in [true, false] {
                let layout = WorkspaceLayout(edge: edge, docked: docked, panelOpen: panel)
                #expect(layout.sidebarVisible == (docked && (edge == .left || edge == .right)))
                #expect(layout.floatingBar == (!docked && (edge == .top || edge == .bottom)))
                #expect(layout.leadingInset == !(edge == .left && docked || edge == .right && panel))
                #expect(layout.trailingInset == !(edge == .right && docked || edge != .right && panel))
            }
        }
    }
}
