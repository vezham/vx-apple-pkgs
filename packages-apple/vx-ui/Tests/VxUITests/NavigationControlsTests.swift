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
private final class WheelEvent: NSEvent {
    weak var target: NSWindow?
    var point = NSPoint.zero
    override var window: NSWindow? { target }
    override var locationInWindow: NSPoint { point }
    override var phase: NSEvent.Phase { [] }
    override var momentumPhase: NSEvent.Phase { [] }
    override var hasPreciseScrollingDeltas: Bool { false }
    override var scrollingDeltaX: CGFloat { 5 }
    override var scrollingDeltaY: CGFloat { 0 }
}

@Test @MainActor func unclippedHostDoesNotExtendSwipeTargetIntoEditor() {
    _ = NSApplication.shared
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 400),
                          styleMask: .borderless, backing: .buffered, defer: false)
    let probe = HorizontalSwipeArea.Probe(frame: NSRect(x: 120, y: 350, width: 152, height: 28))
    probe.clipsToBounds = false
    window.contentView?.addSubview(probe)
    let wheel = WheelEvent()
    wheel.target = window
    wheel.point = NSPoint(x: 450, y: 360)
    #expect(!probe.handle(wheel))
    wheel.point = NSPoint(x: 150, y: 220)
    #expect(!probe.handle(wheel))
    wheel.point = NSPoint(x: 150, y: 360)
    #expect(probe.handle(wheel))
    probe.removeFromSuperview()
}

@Test @MainActor func swipeAreaLeavesPointerEventsToItsContents() {
    let probe = HorizontalSwipeArea.Probe(frame: NSRect(x: 0, y: 0, width: 160, height: 90))
    #expect(probe.hitTest(.zero) == nil)
    #expect(!probe.handle(NSEvent()))
}
#endif
