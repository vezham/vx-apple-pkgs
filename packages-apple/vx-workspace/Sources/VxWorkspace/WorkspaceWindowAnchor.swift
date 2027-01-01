#if os(macOS)
import SwiftUI

/// Observe the host window without retaining it or changing the view hierarchy.
public struct WorkspaceWindowAnchor: NSViewRepresentable {
    let configure: @MainActor (NSWindow) -> Void

    public init(_ configure: @escaping @MainActor (NSWindow) -> Void) { self.configure = configure }

    public func makeNSView(context: Context) -> Probe {
        let v = Probe()
        v.configure = configure
        return v
    }

    public func updateNSView(_ v: Probe, context: Context) {
        v.configure = configure
        if let w = v.window { configure(w) }
    }

    public final class Probe: NSView {
        var configure: (@MainActor (NSWindow) -> Void)?
        public override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { configure?(window) }
        }
    }
}
#endif
