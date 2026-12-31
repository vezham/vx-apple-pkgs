#if os(macOS)
import AppKit
import SwiftUI
import VxUI

@MainActor public protocol WorkspaceSidebarWindow: WorkspaceWindow {
    var nsWindow: NSWindow? { get }
    var isFullScreen: Bool { get }
    var isSidebarPeeking: Bool { get set }
    var floatingSidebarResizeDelta: CGFloat { get set }
}

public extension WorkspaceSidebarWindow {
    var floatingSidebarWidth: CGFloat {
        min(sidebarRange.upperBound, max(sidebarRange.lowerBound, sidebarWidth + floatingSidebarResizeDelta))
    }
}

/// Overlay this on the window, aligned with the sidebar. A horizontal workspace can still
/// show the sidebar programmatically for editing a Space, without a second edge trigger.
public struct WorkspaceSidebar<Model: WorkspaceSidebarWindow, Sidebar: View>: View {
    @State private var peekReveal: Task<Void, Never>?
    private let model: Model
    private let edge: WorkspaceEdge
    private let animation: Animation
    private let holdOpen: @MainActor () -> Bool
    private let sidebar: () -> Sidebar
    private var onRight: Bool { edge == .right }
    private var revealAtEdge: Bool { !edge.isHorizontal }

    public init(_ model: Model, edge: WorkspaceEdge, animation: Animation = .easeInOut(duration: 0.2),
                holdOpen: @escaping @MainActor () -> Bool = { false },
                @ViewBuilder sidebar: @escaping () -> Sidebar) {
        self.model = model
        self.edge = edge
        self.animation = animation
        self.holdOpen = holdOpen
        self.sidebar = sidebar
    }

    public var body: some View {
        if !model.workspaceLayout(at: edge).sidebarVisible { peekingSidebar }
    }

    private var peekingSidebar: some View {
        ZStack(alignment: onRight ? .trailing : .leading) {
            // The overlay can swallow the old gutter's exit event. Create a fresh tracking
            // area each time the sidebar closes, entirely outside the clickable page.
            if revealAtEdge && !model.isSidebarPeeking {
                Color.clear
                    .frame(width: model.workspaceGutter)
                    .contentShape(.rect)
                    .background {
                        MacHoverArea { inside in
                            peekReveal?.cancel()
                            guard inside, !model.isSidebarPeeking else { return }
                            peekReveal = Task { @MainActor in
                                try? await Task.sleep(for: .seconds(SidebarPeek.revealDwell))
                                guard !Task.isCancelled, NSEvent.pressedMouseButtons == 0,
                                      pointerInside(width: model.workspaceGutter) else { return }
                                withAnimation(animation) { model.isSidebarPeeking = true }
                            }
                        }
                        .id(model.isFullScreen)
                    }
            }
            if model.isSidebarPeeking {
                sidebar()
                    .frame(width: model.floatingSidebarWidth)
                    .clipShape(.rect(cornerRadius: 12, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 16, x: onRight ? -4 : 4)
                    .overlay(alignment: onRight ? .leading : .trailing) {
                        FloatingSidebarDivider(onDrag: { delta in
                            model.floatingSidebarResizeDelta = onRight ? -delta : delta
                        }, onEnd: { delta in
                            model.floatingSidebarResizeDelta = onRight ? -delta : delta
                            model.sidebarWidth = model.floatingSidebarWidth
                            model.floatingSidebarResizeDelta = 0
                        }, onReset: { model.sidebarWidth = model.defaultSidebarWidth })
                            .frame(width: model.workspaceGutter)
                            .accessibilityHidden(true)
                    }
                    .padding(6)
                    .contentShape(.rect)
                    // Move the laid-out panel as a unit, including any lazy rows.
                    .geometryGroup()
                    .transition(.move(edge: onRight ? .trailing : .leading))
            }
        }
        .frame(maxHeight: .infinity)
        .onDisappear {
            peekReveal?.cancel()
            model.floatingSidebarResizeDelta = 0
        }
        .task(id: model.isSidebarPeeking) {
            guard model.isSidebarPeeking else { return }
            var away: TimeInterval = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(SidebarPeek.checkEvery))
                guard !Task.isCancelled, model.isSidebarPeeking else { return }
                let holds = SidebarPeek.Holds(pointerInside: pointerInside(width: model.floatingSidebarWidth + 12),
                    popoverOpen: sidebarPopoverOpen,
                    tracking: RunLoop.main.currentMode == .eventTracking || NSEvent.pressedMouseButtons != 0,
                    heldOpen: holdOpen())
                away = SidebarPeek.away(after: holds, previous: away, step: SidebarPeek.checkEvery)
                if SidebarPeek.shouldHide(away: away) {
                    withAnimation(animation) { model.isSidebarPeeking = false }
                    return
                }
            }
        }
    }

    /// Where the pointer really is, rather than what the last hover event said.
    private func pointerInside(width: CGFloat) -> Bool {
        guard let window = model.nsWindow, let content = window.contentView else { return false }
        let p = window.mouseLocationOutsideOfEventStream
        let inHorizontalRange = onRight ? p.x >= content.bounds.width - width && p.x <= content.bounds.width + 1
                                        : p.x >= -1 && p.x <= width
        return inHorizontalRange && p.y >= 0 && p.y <= content.bounds.height
    }

    private var sidebarPopoverOpen: Bool {
        model.nsWindow?.childWindows?.contains {
            $0.isVisible && String(describing: type(of: $0)).contains("Popover")
        } == true
    }
}

private struct FloatingSidebarDivider: NSViewRepresentable {
    var onDrag: (CGFloat) -> Void
    var onEnd: (CGFloat) -> Void
    var onReset: () -> Void

    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ view: Handle, context: Context) { view.divider = self }

    final class Handle: NSView {
        var divider: FloatingSidebarDivider?
        private var startX: CGFloat?

        override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeLeftRight) }

        override func mouseDown(with event: NSEvent) {
            if event.clickCount == 2 {
                startX = nil
                divider?.onReset()
            } else {
                startX = event.locationInWindow.x
            }
        }

        override func mouseDragged(with event: NSEvent) {
            if let startX { divider?.onDrag(event.locationInWindow.x - startX) }
        }

        override func mouseUp(with event: NSEvent) {
            if let startX { divider?.onEnd(event.locationInWindow.x - startX) }
            startX = nil
        }
    }
}

#endif
