import CoreGraphics
import Foundation
import Testing
@testable import VxWorkspace

// Captured from the 1.1.77 encoder, independent of the current Swift type names.
@Test func readsExistingNestedLayoutWithoutChangingItsWireFormat() throws {
    let data = Data(#"{"divided":{"_0":"sideBySide","_1":0.375,"_2":{"pane":{"_0":"00000000-0000-0000-0000-000000000001"}},"_3":{"divided":{"_0":"stacked","_1":0.7,"_2":{"pane":{"_0":"00000000-0000-0000-0000-000000000002"}},"_3":{"pane":{"_0":"00000000-0000-0000-0000-000000000003"}}}}}}"#.utf8)
    let tree = try JSONDecoder().decode(WorkspaceSplit.self, from: data)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    #expect(try encoder.encode(tree) == data)
    let frames = tree.placement(in: CGRect(x: 0, y: 0, width: 808, height: 508), gutter: 8)
    #expect(frames.panes[tree.tabs[0]] == CGRect(x: 0, y: 0, width: 300, height: 508))
    #expect(frames.panes[tree.tabs[1]] == CGRect(x: 308, y: 0, width: 500, height: 350))
    #expect(frames.panes[tree.tabs[2]] == CGRect(x: 308, y: 358, width: 500, height: 150))
    #expect(frames.dividers.map(\.id) == [0, 1])
    #expect(tree.resized(at: 1, by: 1).placement(in: .zero, gutter: 8).dividers.map(\.ratio) == [0.375, 0.85])
    #expect(tree.resized(at: 0, by: .nan) == tree)
    #expect(tree.replacing(tree.tabs[1], with: nil)?.tabs == [tree.tabs[0], tree.tabs[2]])
}

@Test func dropGeometryAndLimits() throws {
    let a = UUID(), b = UUID(), c = UUID(), d = UUID()
    let tree = WorkspaceSplit.divided(.sideBySide, 0.5, .pane(a), .pane(b))
    let frame = CGRect(x: 215, y: 64, width: 808, height: 600)
    #expect(tree.drop(c, at: .zero, in: frame, gutter: 8) == nil)
    #expect(tree.drop(c, at: CGPoint(x: 620, y: 150), in: frame, gutter: 8) == nil)
    #expect(tree.drop(b, at: CGPoint(x: 222, y: 300), in: frame, gutter: 8) == nil)
    let above = try #require(tree.drop(c, at: CGPoint(x: 780, y: 70), in: frame, gutter: 8))
    #expect(above.paneID == b && above.axis == .stacked && above.before)
    let next = try #require(tree.splitting(b, with: c, on: above.axis, before: above.before))
    #expect(next.tabs == [a, c, b])
    #expect(next.placement(in: CGRect(origin: .zero, size: frame.size), gutter: 8).panes[c] == above.preview)
    let fallback = try #require(next.drop(d, at: CGPoint(x: 780, y: 70), in: frame, gutter: 8))
    #expect(fallback.axis == .sideBySide && fallback.paneID == c)
    #expect(next.drop(d, at: CGPoint(x: 780, y: 70), in: frame, gutter: 8, allow: { _, _ in false }) == nil)
}

@Test func multiSelectionReordering() throws {
    let frames = [0: CGRect(x: 0, y: 0, width: 120, height: 32),
                  1: CGRect(x: 124, y: 0, width: 80, height: 32),
                  2: CGRect(x: 208, y: 0, width: 90, height: 32)]
    let strip = WorkspaceTabStrip(rows: [0, 1, 2], moving: [0, 2], frames: frames, spacing: 4)
    let source = try #require(frames[0])
    #expect(strip.insertion(at: CGPoint(x: 52, y: 5), frame: source, grabOffset: 48) == nil)
    let target = try #require(strip.insertion(at: CGPoint(x: 350, y: 5), frame: source, grabOffset: 48))
    #expect(target.target == 1 && target.after)
    #expect(strip.offsets(for: target) == [1: -124])
}

@Test func heldSidebarOnlyHidesAfterGracePeriod() {
    let holds = [SidebarPeek.Holds(pointerInside: true), .init(pointerInside: false, tracking: true),
                 .init(pointerInside: false, heldOpen: true), .init(pointerInside: false, popoverOpen: true)]
    for hold in holds {
        #expect(SidebarPeek.away(after: hold, previous: 1, step: SidebarPeek.checkEvery) == 0)
    }
    #expect(!SidebarPeek.shouldHide(away: SidebarPeek.hideDelay - SidebarPeek.checkEvery))
    #expect(SidebarPeek.shouldHide(away: SidebarPeek.hideDelay))
}
