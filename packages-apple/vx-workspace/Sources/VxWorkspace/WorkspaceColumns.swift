#if os(macOS)
import AppKit
import SwiftUI

/// Supply one observable owner per window. The app owns persistence, panel identity and content.
@MainActor public protocol WorkspaceWindow: AnyObject, Observable {
    var sidebarWidth: CGFloat { get set }
    var panelWidth: CGFloat { get set }
    var sidebarRange: ClosedRange<CGFloat> { get }
    var panelRange: ClosedRange<CGFloat> { get }
    var defaultSidebarWidth: CGFloat { get }
    var minimumContentWidth: CGFloat { get }
    var workspaceGutter: CGFloat { get }
    var dockDuration: Double { get }
    var workspacePanelOpen: Bool { get }
    var isSidebarDocked: Bool { get }
    func setSidebarDocked(_ docked: Bool)
    func closeWorkspacePanel()
    func didMountContent(_ view: NSView)
    func forwardsLiveResize(to view: NSView) -> Bool
}

public extension WorkspaceWindow {
    var sidebarRange: ClosedRange<CGFloat> { 210...440 }
    var panelRange: ClosedRange<CGFloat> { 240...560 }
    var defaultSidebarWidth: CGFloat { 260 }
    var minimumContentWidth: CGFloat { 320 }
    var workspaceGutter: CGFloat { 6 }
    var dockDuration: Double { 0.22 }
    var workspacePanelOpen: Bool { false }
    func closeWorkspacePanel() {}
    func didMountContent(_ view: NSView) {}
    func forwardsLiveResize(to view: NSView) -> Bool { false }
    func workspaceLayout(at edge: WorkspaceEdge) -> WorkspaceLayout {
        WorkspaceLayout(edge: edge, docked: isSidebarDocked, panelOpen: workspacePanelOpen)
    }
}

/// Stable native hosts keep the editor, its first responder and scroll position across
/// presentation changes. Read mutable content from observable models inside the supplied views.
/// Pass environment values explicitly as each native host is a separate SwiftUI root.
public struct WorkspaceColumns<Model: WorkspaceWindow, Sidebar: View, Content: View, Panel: View>: View {
    private let model: Model
    private let edge: WorkspaceEdge
    private let sidebar: Sidebar
    private let content: Content
    private let panel: Panel

    public init(_ model: Model, edge: WorkspaceEdge, @ViewBuilder sidebar: () -> Sidebar,
                @ViewBuilder content: () -> Content, @ViewBuilder panel: () -> Panel) {
        self.model = model
        self.edge = edge
        self.sidebar = sidebar()
        self.content = content()
        self.panel = panel()
    }

    public var body: some View {
        Host(model: model, layout: model.workspaceLayout(at: edge),
             sidebar: sidebar, content: content, panel: panel)
            .id(Identity(owner: ObjectIdentifier(model), onRight: edge == .right))
    }

    private struct Identity: Hashable {
        let owner: ObjectIdentifier
        let onRight: Bool
    }

    private struct Host: NSViewControllerRepresentable {
        let model: Model
        let layout: WorkspaceLayout
        let sidebar: Sidebar
        let content: Content
        let panel: Panel

        func makeNSViewController(context: Context) -> ColumnsController {
            ColumnsController(model: model, layout: layout, sidebar: host(sidebar),
                              content: host(content), panel: host(panel))
        }

        func updateNSViewController(_ controller: ColumnsController, context: Context) {
            controller.setColumns(sidebarDocked: layout.sidebarVisible, panelOpen: layout.panelOpen)
        }

        private func host<V: View>(_ view: V) -> NSViewController {
            let host = NSHostingController(rootView: view.ignoresSafeArea())
            host.sizingOptions = []
            host.safeAreaRegions = []
            host.view.wantsLayer = true
            host.view.layer?.backgroundColor = .clear
            return host
        }
    }
}

private final class ColumnsController: NSSplitViewController {
    private let model: any WorkspaceWindow
    private let sidebarItem: NSSplitViewItem
    private let pageItem: NSSplitViewItem
    private let panelItem: NSSplitViewItem
    private var startsDocked: Bool
    private var startsOpen: Bool
    private var placed = false
    private var updateScheduled = false
    private let sidebarOnRight: Bool

    init(model: any WorkspaceWindow, layout: WorkspaceLayout,
         sidebar: NSViewController, content: NSViewController, panel: NSViewController) {
        self.model = model
        self.sidebarOnRight = layout.edge == .right
        startsDocked = layout.sidebarVisible
        startsOpen = layout.panelOpen
        sidebarItem = NSSplitViewItem(viewController: sidebar)
        pageItem = NSSplitViewItem(viewController: content)
        panelItem = NSSplitViewItem(viewController: panel)
        super.init(nibName: nil, bundle: nil)

        sidebarItem.canCollapse = true
        sidebarItem.minimumThickness = model.sidebarRange.lowerBound
        sidebarItem.maximumThickness = model.sidebarRange.upperBound
        // The page takes up a window resize; the side columns keep their widths.
        sidebarItem.holdingPriority = .init(sidebarOnRight ? 250 : 260)
        pageItem.holdingPriority = .init(240)
        pageItem.minimumThickness = model.minimumContentWidth
        panelItem.canCollapse = true
        panelItem.minimumThickness = model.panelRange.lowerBound
        panelItem.maximumThickness = model.panelRange.upperBound
        // The trailing column needs lower holding priority than the leading column to follow
        // its divider. The page has the lowest priority so it absorbs window resizes.
        panelItem.holdingPriority = .init(sidebarOnRight ? 260 : 250)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func loadView() {
        let split = WorkspaceSplitView()
        split.gutter = model.workspaceGutter
        split.needsResizeEvents = { [weak self] view in self?.model.forwardsLiveResize(to: view) == true }
        split.isVertical = true
        split.dividerStyle = .thin
        split.pageView = { [weak self] in self?.pageItem.viewController.view }
        split.onDragEnded = { [weak self] moved in if moved { self?.saveWidths() } }
        split.resetSidebarAt = { [weak self] x in
            guard let self, !sidebarItem.isCollapsed else { return false }
            let sidebar = sidebarItem.viewController.view
            let frame = sidebar.convert(sidebar.bounds, to: splitView)
            let edge = sidebarOnRight ? frame.minX : frame.maxX
            let intoDivider = sidebarOnRight ? edge - x : x - edge
            guard (-3...(splitView.dividerThickness + 3)).contains(intoDivider) else { return false }
            setWidth(model.defaultSidebarWidth, onRight: sidebarOnRight)
            saveWidths()
            return true
        }
        splitView = split
        super.loadView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        addSplitViewItem(sidebarOnRight ? panelItem : sidebarItem)
        addSplitViewItem(pageItem)
        model.didMountContent(pageItem.viewController.view)
        addSplitViewItem(sidebarOnRight ? sidebarItem : panelItem)
    }

    /// Sets the saved widths once there's a size to set them in, then collapses what starts closed.
    /// Collapsed columns come back at the width they had, so both are placed open first.
    override func viewDidLayout() {
        super.viewDidLayout()
        guard !placed, splitView.bounds.width > 0 else { return }
        placed = true
        setWidth(model.sidebarWidth, onRight: sidebarOnRight)
        setWidth(model.panelWidth, onRight: !sidebarOnRight)
        sidebarItem.isCollapsed = !startsDocked
        panelItem.isCollapsed = !startsOpen
        // SwiftUI may measure the split at its minimum size before assigning
        // the window's content frame. Restore visible widths after that pass.
        DispatchQueue.main.async { [weak self] in self?.restoreWidths() }
    }

    func setColumns(sidebarDocked: Bool, panelOpen: Bool) {
        guard startsDocked != sidebarDocked || startsOpen != panelOpen else { return }
        startsDocked = sidebarDocked
        startsOpen = panelOpen
        // Collapsing an NSSplitViewItem immediately lays out the hosted SwiftUI
        // views. Let the representable finish rendering first, and coalesce
        // changes to both columns into one resize using the latest state.
        guard placed, !updateScheduled else { return }
        updateScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.updateScheduled = false
            self.animateColumns()
        }
    }

    /// An interrupted animation (another toggle, a layout pass) can leave a column where it was: put
    /// both on what the app now wants.
    /// An open column also gets its saved width back, which an interrupted collapse can shrink.
    private func settle() {
        for item in [sidebarItem, panelItem] where item.isCollapsed != wantsCollapsed(item) {
            item.isCollapsed = wantsCollapsed(item)
        }
        restoreWidths()
    }

    private func restoreWidths() {
        if !sidebarItem.isCollapsed, abs(sidebarItem.viewController.view.frame.width - model.sidebarWidth) > 1 {
            setWidth(model.sidebarWidth, onRight: sidebarOnRight)
        }
        if !panelItem.isCollapsed, abs(panelItem.viewController.view.frame.width - model.panelWidth) > 1 {
            setWidth(model.panelWidth, onRight: !sidebarOnRight)
        }
    }

    private func setWidth(_ width: CGFloat, onRight: Bool) {
        let position = onRight ? splitView.bounds.width - width - splitView.dividerThickness : width
        splitView.setPosition(position, ofDividerAt: onRight ? 1 : 0)
    }

    /// Whether `item` should be collapsed, from the app's state (not from the split view, which can be
    /// mid-animation).
    private func wantsCollapsed(_ item: NSSplitViewItem) -> Bool {
        item === sidebarItem ? !startsDocked : !startsOpen
    }

    private func animateColumns() {
        let changes = [sidebarItem, panelItem].filter { $0.isCollapsed != wantsCollapsed($0) }
        guard !changes.isEmpty else { return }
        let targets = (splitView as? WorkspaceSplitView)?.beginLiveResize() ?? []
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : model.dockDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            context.allowsImplicitAnimation = true
            for item in changes { item.animator().isCollapsed = wantsCollapsed(item) }
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                WorkspaceSplitView.endLiveResize(targets)
                self?.settle()
            }
        }
    }

    private func saveWidths() {
        if !sidebarItem.isCollapsed { model.sidebarWidth = sidebarItem.viewController.view.frame.width }
        if !panelItem.isCollapsed { model.panelWidth = panelItem.viewController.view.frame.width }
        // Dragged shut past the minimum: the app's state follows.
        if sidebarItem.isCollapsed == startsDocked { model.setSidebarDocked(!sidebarItem.isCollapsed) }
        if panelItem.isCollapsed, model.workspacePanelOpen { model.closeWorkspacePanel() }
    }

    // MARK: Split view delegate

    // A divider outside a collapsed item conflicts with AppKit's safe-area
    // constraints. WorkspaceCanvas supplies the same inset at the exposed edge.
    override func splitView(_ splitView: NSSplitView, shouldHideDividerAt dividerIndex: Int) -> Bool {
        let neighbour = sidebarOnRight ? (dividerIndex == 0 ? panelItem : sidebarItem)
                                       : (dividerIndex == 0 ? sidebarItem : panelItem)
        return neighbour.isCollapsed
    }

    /// A collapsed column's divider can't be dragged open; the buttons and shortcuts open it.
    override func splitView(_ splitView: NSSplitView, effectiveRect proposedEffectiveRect: NSRect,
                            forDrawnRect drawnRect: NSRect, ofDividerAt dividerIndex: Int) -> NSRect {
        let neighbour = sidebarOnRight ? (dividerIndex == 0 ? panelItem : sidebarItem)
                                       : (dividerIndex == 0 ? sidebarItem : panelItem)
        if neighbour.isCollapsed { return .zero }
        // A little wider than drawn, so the edge is easy to catch.
        return proposedEffectiveRect.insetBy(dx: -3, dy: 0)
    }
}

/// The split view itself: clear dividers as wide as the gap around the page, and live-resize
/// signalling to the opted-in views while one drags.
public final class WorkspaceSplitView: NSSplitView {
    var pageView: () -> NSView? = { nil }
    /// After a click on a divider: whether it actually moved anything.
    var onDragEnded: (_ moved: Bool) -> Void = { _ in }
    var resetSidebarAt: (CGFloat) -> Bool = { _ in false }

    fileprivate var gutter: CGFloat = 6
    fileprivate var needsResizeEvents: (NSView) -> Bool = { _ in false }

    public override var dividerThickness: CGFloat { gutter }
    public override var dividerColor: NSColor { .clear }
    public override func drawDivider(in rect: NSRect) {}

    /// NSSplitView tracks a divider drag inside `mouseDown`, so this brackets the whole drag.
    public override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2, resetSidebarAt(convert(event.locationInWindow, from: nil).x) { return }
        let targets = beginLiveResize()
        let before = subviews.map(\.frame)
        super.mouseDown(with: event)
        Self.endLiveResize(targets)
        // A plain click on a divider (or the gap around the page) mustn't touch the app's state.
        onDragEnded(subviews.map(\.frame) != before)
    }

    /// Notify content views that opted in to live resize during a divider drag.
    func beginLiveResize() -> [NSView] {
        guard let root = pageView() else { return [] }
        let targets = resizeTargets(in: root)
        targets.forEach { $0.viewWillStartLiveResize() }
        return targets
    }

    static func endLiveResize(_ targets: [NSView]) {
        targets.forEach { $0.viewDidEndLiveResize() }
    }

    private func resizeTargets(in view: NSView) -> [NSView] {
        if needsResizeEvents(view) { return [view] }
        return view.subviews.flatMap(resizeTargets)
    }
}

#endif
