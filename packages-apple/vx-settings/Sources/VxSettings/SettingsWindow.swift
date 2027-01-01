#if os(macOS)
import SwiftUI

/// Hosts the app's settings pages with scoped search, history and links to individual controls.
public struct SettingsWindow<Icon: View, Background: View, Detail: View>: View {
    @Binding private var navigation: SettingsNavigation
    private let searchFocus: FocusState<Bool>.Binding
    private let catalog: SettingsCatalog
    private let appName: String
    private let appPane: String
    private let icon: () -> Icon
    private let background: () -> Background
    private let destination: (String) -> Detail

    public init(navigation: Binding<SettingsNavigation>, searchFocus: FocusState<Bool>.Binding,
                catalog: SettingsCatalog, appName: String, appPane: String = "app",
                @ViewBuilder icon: @escaping () -> Icon,
                @ViewBuilder background: @escaping () -> Background = { EmptyView() },
                @ViewBuilder destination: @escaping (String) -> Detail) {
        _navigation = navigation
        self.searchFocus = searchFocus
        self.catalog = catalog
        self.appName = appName
        self.appPane = appPane
        self.icon = icon
        self.background = background
        self.destination = destination
    }

    private func title(_ id: String?) -> String? { catalog.panes.first { $0.id == id }?.title }

    public var body: some View {
        let page = navigation.page
        let results = catalog.index.matches(page.query)
        let selected = page.showingResults ? page.scope : catalog.category(for: page.pane)
        NavigationSplitView {
            SettingsSidebar(navigation: $navigation, searchFocus: searchFocus, groups: catalog.groups,
                            selectedCategory: selected, matches: results) { pane, active in
                if pane.id == appPane {
                    icon().frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(pane.title).fontWeight(.semibold)
                        Text(appName).font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    pane.icon
                    Text(pane.title).fontWeight(active ? .semibold : .regular)
                }
            }
            .background { background() }
            .frame(width: 215)
            .navigationSplitViewColumnWidth(215)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            Group {
                if page.showingResults {
                    SettingsSearchResults(navigation: $navigation,
                                          results: results.filter { page.scope == nil || page.scope == $0.category },
                                          title: title(page.scope) ?? "All Settings")
                } else {
                    ScrollViewReader { proxy in
                        destination(page.pane).id(page.pane).task(id: page.target) {
                            guard let target = page.target else { return }
                            await Task.yield()
                            if !Task.isCancelled { proxy.scrollTo(target, anchor: .center) }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { background() }
            .toolbarBackground(.visible, for: .windowToolbar)
            .navigationTitle(page.showingResults ? "Search" : title(page.pane) ?? "Settings")
            .toolbar { SettingsHistoryControls(navigation: $navigation) }
        }
        .settingsWindowSize()
    }
}

public struct SettingsTabLayout: View {
    @Binding private var position: String

    public init(position: Binding<String>) { _position = position }

    public var body: some View {
        SettingsSegments("Tab layout", selection: $position, options: [
            ("top", "Above", "rectangle.topthird.inset.filled"),
            ("left", "Left", "sidebar.left"), ("right", "Right", "sidebar.right"),
            ("bottom", "Below", "rectangle.bottomthird.inset.filled")
        ])
    }
}

public struct SettingsSidebarBehavior: View {
    @Binding private var docked: Bool

    public init(docked: Binding<Bool>) { _docked = docked }

    public var body: some View {
        Picker("Sidebar behavior", selection: $docked) {
            Text("Always show").tag(true)
            Text("Reveal on hover").tag(false)
        }
    }
}
#endif
