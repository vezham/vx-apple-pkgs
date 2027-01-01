#if os(macOS)
import AppKit
import SwiftUI

/// A non-activating preview that does not forward a drag into the underlying document.
@MainActor
public final class WorkspaceDragPreview {
    private let panel: NSPanel

    public init<Content: View>(size: CGSize, window: NSWindow, @ViewBuilder content: () -> Content) {
        panel = NSPanel(contentRect: CGRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.isExcludedFromWindowsMenu = true
        panel.collectionBehavior = [.fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.hasShadow = true
        panel.appearance = window.effectiveAppearance
        panel.contentView = NSHostingView(rootView: content().frame(width: size.width, height: size.height))
    }

    public func show(at point: CGPoint, in window: NSWindow) {
        panel.setFrameTopLeftPoint(point)
        if panel.parent == nil {
            window.addChildWindow(panel, ordered: .above)
            panel.orderFront(nil)
        }
    }

    public func dismiss() {
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
        panel.contentView = nil
    }
}
#endif
