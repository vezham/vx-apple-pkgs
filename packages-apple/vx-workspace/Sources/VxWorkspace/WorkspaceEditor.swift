import SwiftUI
import VxUI

/// The host owns collection contents, ordering, and selection.
public protocol WorkspaceCollection: Identifiable where ID: Sendable {
    var name: String { get }
    var icon: String { get }
    var tint: Color { get }
}

#if os(macOS)
public extension View {
    /// Keep the same host mounted as the floating sidebar changes sides.
    func workspaceSidebarOverlay<Sidebar: View>(edge: WorkspaceEdge,
                                                @ViewBuilder sidebar: () -> Sidebar) -> some View {
        overlay(alignment: edge == .right ? .trailing : .leading, content: sidebar)
    }
}


@MainActor @Observable
private final class EditorWindow: WorkspaceSidebarWindow {
    @ObservationIgnored weak var nsWindow: NSWindow?
    var isFullScreen = false
    var isSidebarPeeking = false
    var floatingSidebarResizeDelta: CGFloat = 0
    var sidebarRange: ClosedRange<CGFloat> { 250...360 }
    var panelWidth: CGFloat = 300
    var sidebarWidth: CGFloat = min(360, max(250, UserDefaults.standard.object(forKey: "sidebar.width") as? Double ?? 268)) {
        didSet { UserDefaults.standard.set(sidebarWidth, forKey: "sidebar.width") }
    }
    var isSidebarDocked = UserDefaults.standard.object(forKey: "sidebar.docked") as? Bool ?? true
    func setSidebarDocked(_ docked: Bool) {
        isSidebarPeeking = false
        isSidebarDocked = docked
    }
}

public struct WorkspaceAction: View {
    var title: String
    var symbol: String
    var run: () -> Void
    @State private var hovering = false

    public init(title: String, symbol: String, run: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.run = run
    }

    public var body: some View {
        Button(action: run) {
            Image(systemName: symbol).font(.system(size: 14, weight: .medium))
                .frame(width: 28, height: 28)
                .background(.primary.opacity(hovering ? 0.11 : 0), in: .rect(cornerRadius: 8))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hovering = $0 }.help(title).accessibilityLabel(title)
    }
}

/// Keep the editor inside the same SwiftUI scene so selection, undo and sheets survive every layout.
public struct WorkspaceEditor<Collection: WorkspaceCollection, Tab: Hashable, ScopeMenu: View, Rows: View, Tabs: View, Page: View, Notice: View>: View {
    let navigation: WorkspaceCollectionNavigation<Collection>
    private let move: ((Collection.ID, Collection.ID) -> Void)?
    private let fixedPrefix: Int
    private var collections: [Collection] { navigation.collections }
    private var current: Collection.ID? { navigation.current }
    private func select(_ id: Collection.ID) { navigation.select(id) }
    let addTitle: String
    let add: () -> Void
    let createTitle: String
    let createSymbol: String
    let create: () -> Void
    let quick: () -> Void
    @Binding var query: String
    let activeTab: Tab?
    var popoverOpen = false
    @ViewBuilder var scopeMenu: (Bool) -> ScopeMenu
    @ViewBuilder var rows: () -> Rows
    @ViewBuilder var tabs: () -> Tabs
    @ViewBuilder var page: () -> Page
    @ViewBuilder var notice: () -> Notice
    private let barHeight: CGFloat = 42

    private let defaultTint: Color

    public init(navigation: WorkspaceCollectionNavigation<Collection>,
                fixedPrefix: Int = 0, move: ((Collection.ID, Collection.ID) -> Void)? = nil,
                defaultTint: Color = .accentColor, addTitle: String, add: @escaping () -> Void,
                createTitle: String, createSymbol: String, create: @escaping () -> Void,
                quick: @escaping () -> Void, query: Binding<String>, activeTab: Tab?, popoverOpen: Bool = false,
                @ViewBuilder scopeMenu: @escaping (Bool) -> ScopeMenu, @ViewBuilder rows: @escaping () -> Rows,
                @ViewBuilder tabs: @escaping () -> Tabs, @ViewBuilder page: @escaping () -> Page,
                @ViewBuilder notice: @escaping () -> Notice = { EmptyView() }) {
        self.navigation = navigation
        self.move = move
        self.fixedPrefix = fixedPrefix
        self.defaultTint = defaultTint
        self.addTitle = addTitle
        self.add = add
        self.createTitle = createTitle
        self.createSymbol = createSymbol
        self.create = create
        self.quick = quick
        _query = query
        self.activeTab = activeTab
        self.popoverOpen = popoverOpen
        self.scopeMenu = scopeMenu
        self.rows = rows
        self.tabs = tabs
        self.page = page
        self.notice = notice
    }

    @AppStorage("sidebar.position") private var position = "left"
    @AppStorage("sidebar.docked") private var docked = true
    @AppStorage("glass") private var glass = true
    @AppStorage("sidebar.tinted") private var tinted = true
    @State private var model = EditorWindow()
    @State private var pages = EditorPages<Collection.ID>()
    @State private var swipe = WorkspaceSpaceSwipe<EditorPages<Collection.ID>>()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealing = false
    @State private var initialWidth: CGFloat?
    @Environment(\.openSettings) private var openSettings
    @FocusState private var searching: Bool
    private var edge: WorkspaceEdge { WorkspaceEdge(preference: position) }
    private var tint: Color { collections.first { $0.id == current }?.tint ?? defaultTint }
    private var layout: WorkspaceLayout { model.workspaceLayout(at: edge) }

    public var body: some View {
        HStack(spacing: 0) {
            if layout.sidebarVisible && edge == .left { column }
            WorkspaceCanvas(layout, revealing: $revealing, glass: glass, fullScreen: model.isFullScreen,
                            popoverOpen: edge.isHorizontal && (searching || popoverOpen)) { showingBar in
                editorPage(showingBar: showingBar)
            } bar: { _, _ in horizontalBar }
            if layout.sidebarVisible && edge == .right { column }
        }
        .background { backdrop }
        .workspaceSidebarOverlay(edge: edge) {
            WorkspaceSidebar(model, edge: edge, holdOpen: { searching || popoverOpen }) {
                verticalBar.background { backdrop }
            }
        }
        .background(WorkspaceWindowAnchor { window in
            guard window !== model.nsWindow else { return }
            model.nsWindow = window
            WindowButtonsView.titleBarButtons(of: window).forEach { $0.isHidden = !window.styleMask.contains(.fullScreen) }
        })
        .ignoresSafeArea()
        .onChange(of: docked, initial: true) { _, value in model.setSidebarDocked(value); reset() }
        .focusedSceneValue(\.workspaceCollectionActions, WorkspaceCollectionActions(
            step: navigation.step, hasPrevious: navigation.order.first != current, hasNext: collections.last?.id != current))
        .onChange(of: navigation.order, initial: true) { _, ids in
            swipe.reset()
            pages.pages = ids.map(EditorPages<Collection.ID>.Page.init)
        }
        .onChange(of: current, initial: true) { _, id in
            swipe.reset()
            pages.selectedSpaceID = id
        }
        .onChange(of: popoverOpen) { _, _ in swipe.reset() }
        .onDisappear { swipe.reset(); pages.select = nil }
        .onChange(of: edge) { _, _ in reset() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { changeScreen($0) }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) { changeScreen($0) }
    }

    private func editorPage(showingBar: Bool) -> some View {
        let bottom = showingBar && edge == .bottom ? barHeight : 0
        let sidebar: CGFloat = model.isSidebarPeeking ? model.floatingSidebarWidth + 12 : 0
        return page()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor), in: .rect(cornerRadius: 12))
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
            .overlay(alignment: .bottomTrailing) {
                notice().padding(10)
                    .workspaceNoticeClearance(bottom: bottom, sidebar: sidebar, onRight: edge == .right)
            }
            .padding(.leading, layout.leadingInset ? 6 : 0)
            .padding(.trailing, layout.trailingInset ? 6 : 0)
            .padding(.vertical, 6)
    }

    private func reset() {
        swipe.reset()
        model.isSidebarPeeking = false
        revealing = false
        searching = false
    }

    private func changeScreen(_ note: Notification) {
        guard let window = note.object as? NSWindow, window === model.nsWindow else { return }
        model.isFullScreen = window.styleMask.contains(.fullScreen)
        WindowButtonsView.titleBarButtons(of: window).forEach { $0.isHidden = !model.isFullScreen }
        reset()
    }

    @ViewBuilder private var backdrop: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            if glass { Rectangle().fill(.thinMaterial) }
            if tinted {
                LinearGradient(colors: [tint.opacity(0.21), tint.opacity(0.09)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }

    private var column: some View {
        verticalBar.frame(width: model.sidebarWidth)
            .overlay(alignment: edge == .left ? .trailing : .leading) {
                Color.clear.frame(width: model.workspaceGutter).contentShape(Rectangle())
                    .onHover { inside in if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() } }
                    .onTapGesture(count: 2) { model.sidebarWidth = model.defaultSidebarWidth }
                    .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                        .onChanged { value in
                            let width = initialWidth ?? model.sidebarWidth
                            initialWidth = width
                            let delta = value.translation.width * (edge == .left ? 1 : -1)
                            model.sidebarWidth = min(model.sidebarRange.upperBound, max(model.sidebarRange.lowerBound, width + delta))
                        }
                        .onEnded { _ in initialWidth = nil })
            }
    }

    @ViewBuilder private var controls: some View {
        if !model.isFullScreen { WindowButtons().frame(width: WindowButtons.width, height: 28) }
        WorkspaceAction(title: docked ? "Hide Sidebar" : "Show Sidebar",
                        symbol: edge == .right ? "sidebar.right" : "sidebar.left") { docked.toggle() }
    }

    private var search: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search", text: $query).textFieldStyle(.plain).focused($searching)
                .onExitCommand { query = ""; searching = false }
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                    .buttonStyle(.plain).labelStyle(.iconOnly)
            }
        }
        .padding(.horizontal, 10).frame(height: 34)
        .background(.primary.opacity(0.065), in: .rect(cornerRadius: 10))
        .glassEffect(glass ? .regular : .identity, in: .rect(cornerRadius: 10))
    }

    private var swipeArea: some View {
        HorizontalSwipeArea(onSwipe: { step in
            if !popoverOpen { navigation.step(step) }
        }, onChanged: { delta in
            guard !popoverOpen else { return }
            pages.reduceSpaceMotion = reduceMotion
            pages.select = navigation.select
            swipe.track(delta, in: pages)
        }, onEnded: { delta, velocity, cancelled in
            swipe.release(delta, velocity: velocity, cancelled: cancelled || popoverOpen, in: pages)
        })
        .onDisappear { swipe.reset() }
    }

    private func switching<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        WorkspaceSpacePages(window: pages, swipe: swipe, content: content) { page in
            let item = collections.first { $0.id == page.id }
            HStack(spacing: 6) {
                VxIcon(item?.icon ?? "tray").foregroundStyle(item?.tint ?? defaultTint)
                Text(item?.name ?? navigation.overview).font(.headline).lineLimit(1)
            }
            .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .accessibilityHidden(true).allowsHitTesting(false)
        }
    }

    private var verticalBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                controls
                Spacer()
                WorkspaceAction(title: "Settings", symbol: "gearshape") { openSettings() }
                WorkspaceAction(title: createTitle, symbol: createSymbol, run: create)
            }
            .padding(.horizontal, 3).frame(height: 32)
            .gesture(WindowDragGesture())
            search
            switching {
                VStack(spacing: 8) {
                    scopeMenu(false).frame(maxWidth: .infinity, alignment: .leading)
                    rows().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            HStack(spacing: 6) {
                WorkspaceAction(title: "Quick Open", symbol: "command", run: quick)
                if let first = collections.first {
                    WorkspaceToolRail(tools: collections, selected: current ?? first.id, title: { $0.name },
                                      symbol: { _ in "folder" }, animation: reduceMotion ? nil : .snappy,
                                      show: select, fixedPrefix: fixedPrefix, move: move) { item in
                        Button { select(item.id) } label: {
                            Group {
                                if item.id == current { VxIcon(item.icon) }
                                else { Circle().fill(.secondary.opacity(0.65)).frame(width: 6, height: 6) }
                            }.frame(width: 26, height: 24).contentShape(Rectangle())
                        }.buttonStyle(.plain).help(item.name).accessibilityLabel(item.name)
                            .accessibilityAddTraits(item.id == current ? .isSelected : [])
                    }.frame(height: 26)
                } else { Spacer() }
                WorkspaceAction(title: addTitle, symbol: "rectangle.stack.badge.plus", run: add)
            }
        }.padding(.horizontal, 10).padding(.vertical, 8)
        .background { swipeArea }
    }

    @ViewBuilder private var spaceMenu: some View {
        if !navigation.includesOverview, let item = collections.first(where: { $0.id == current }) {
            Menu {
                ForEach(collections) { space in
                    Button { select(space.id) } label: {
                        Label { Text(space.name) } icon: { VxIcon(space.icon) }
                    }
                }
                Divider()
                Button(addTitle, action: add)
            } label: {
                VxIcon(item.icon).help(item.name)
            }.menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Spaces")
        }
    }

    private var horizontalBar: some View {
        HStack(spacing: 6) {
            controls
            spaceMenu
            // The rest of the strip scrolls tabs horizontally.
            switching { scopeMenu(true).frame(maxWidth: 152) }
                .frame(maxWidth: 152).background { swipeArea }
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 4) { tabs() }
                }
                .scrollIndicators(.hidden)
                .onChange(of: activeTab, initial: true) { _, id in
                    if let id { proxy.scrollTo(id, anchor: .center) }
                }
            }
            search.frame(width: 135)
            WorkspaceAction(title: createTitle, symbol: createSymbol, run: create)
            WorkspaceAction(title: "Quick Open", symbol: "command", run: quick)
            WorkspaceAction(title: "Settings", symbol: "gearshape") { openSettings() }
        }
        .frame(height: barHeight).padding(.horizontal, 12)
        .gesture(WindowDragGesture())
    }
}

#endif
