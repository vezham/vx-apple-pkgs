#if os(iOS)
import SwiftUI
import VxUI

/// Use the same posture and keyboard-aware window rules on iPad and Duo.
public struct WorkspaceMobileEditor<Rows: View, Page: View, Compact: View>: View {
    let tint: Color
    let createSymbol: String
    let create: () -> Void
    let add: () -> Void
    let quick: () -> Void
    @Binding var settings: Bool
    @Binding var query: String
    @ViewBuilder var rows: () -> Rows
    @ViewBuilder var page: () -> Page
    @ViewBuilder var compact: () -> Compact

    private let createTitle: String
    private let addTitle: String
    private let identifier: String

    public init(tint: Color, createTitle: String, addTitle: String, identifier: String = "workspace",
                createSymbol: String, create: @escaping () -> Void, add: @escaping () -> Void,
                quick: @escaping () -> Void, settings: Binding<Bool>, query: Binding<String>,
                @ViewBuilder rows: @escaping () -> Rows, @ViewBuilder page: @escaping () -> Page,
                @ViewBuilder compact: @escaping () -> Compact) {
        self.tint = tint
        self.createTitle = createTitle
        self.addTitle = addTitle
        self.identifier = identifier
        self.createSymbol = createSymbol
        self.create = create
        self.add = add
        self.quick = quick
        _settings = settings
        _query = query
        self.rows = rows
        self.page = page
        self.compact = compact
    }

    @Environment(\.posture) private var posture
    @Environment(\.duoToolbarVerticalEdge) private var verticalBar
    @AppStorage("sidebar.docked") private var docked = true
    private var edge: HorizontalEdge { WorkspaceMobileLayout.sidebarEdge(opposite: verticalBar) }

    public var body: some View {
        if posture == .unfolded {
            // A fully open phone has room for the sidebar in either orientation.
            // The system can move the controls to a horizontal bar during rotation.
            WorkspaceAdaptiveLayout(hasVerticalBar: verticalBar != nil || UIDevice.current.userInterfaceIdiom == .phone) {
                wide
            } portrait: { compact() }
        } else {
            compact()
        }
    }

    private var wide: some View {
        NavigationStack {
            // Let SwiftUI inset the editor directly. Feeding keyboard geometry back into
            // toolbar layout can keep invalidating the view as a display changes.
            WorkspaceMobileSidebar(isDocked: docked, edge: edge, tint: tint, tintOpacity: 0.14,
                                   extendsUnderBars: false) {
                VStack(spacing: 10) {
                    HStack {
                        Button("Settings", systemImage: "gear") { settings = true }
                            .accessibilityIdentifier("\(identifier).settings")
                        Spacer()
                        Button(createTitle, systemImage: createSymbol, action: create)
                            .accessibilityIdentifier("\(identifier).create")
                    }
                    .labelStyle(.iconOnly).buttonStyle(.glass)
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Search", text: $query)
                        if !query.isEmpty {
                            Button("Clear", systemImage: "xmark.circle.fill") { query = "" }.labelStyle(.iconOnly)
                        }
                    }.padding(10).background(.quaternary, in: .rect(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 8) {
                        rows()
                    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    HStack {
                        Button("Quick Open", systemImage: "command", action: quick).keyboardShortcut("k")
                        Spacer()
                        Button(addTitle, systemImage: "rectangle.stack.badge.plus", action: add)
                    }.buttonStyle(.glass).labelStyle(.iconOnly)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .accessibilityElement(children: .contain)
                .accessibilityHidden(!docked)
            } content: {
                page().frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(uiColor: .systemBackground))
            }
            .toolbar {
                ToolbarItem(placement: verticalBar == nil ? .topBarLeading : .bottomBar) {
                    Button(docked ? "Hide Sidebar" : "Show Sidebar",
                           systemImage: edge == .leading ? "sidebar.left" : "sidebar.right") { docked.toggle() }
                        .accessibilityIdentifier("\(identifier).sidebar")
                }.duoPinnedToVerticalBar()
                if !docked {
                    ToolbarItem(placement: .primaryAction) {
                        Button(createTitle, systemImage: createSymbol, action: create)
                            .accessibilityIdentifier("\(identifier).create")
                    }.duoPinnedToVerticalBar()
                }
            }
            .duoVerticalBarPrefersOurItems()
        }
    }
}
#endif
