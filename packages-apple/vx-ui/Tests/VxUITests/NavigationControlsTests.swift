import SwiftUI
import Testing
import VxUI

@Test @MainActor func tabLabelsCanComeFromAnAppOrItsRawValues() {
    enum Choice: String, CaseIterable { case cards, list }
    let selection = Binding.constant(Choice.cards)
    let tabs = GlassTabs(selection: selection, options: Choice.allCases, count: { $0 == .cards ? 2 : nil })
    let icons = GlassTabs(selection: selection, options: Choice.allCases, iconsOnly: true,
                          title: { $0.rawValue.capitalized }, symbol: { _ in "square" })
    _ = tabs.body
    _ = icons.body
}

#if os(macOS)
@Test @MainActor func swipeAreaLeavesPointerEventsToItsContents() {
    let probe = HorizontalSwipeArea.Probe(frame: NSRect(x: 0, y: 0, width: 160, height: 90))
    #expect(probe.hitTest(.zero) == nil)
    #expect(!probe.handle(NSEvent()))
}
#endif
