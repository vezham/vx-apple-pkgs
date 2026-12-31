#if os(macOS)
import SwiftUI

/// Searchable groups with per-category scopes. The app supplies the destination labels.
public struct SettingsSidebar<Pane: Identifiable, Row: View>: View where Pane.ID == String {
    @Binding private var navigation: SettingsNavigation
    private let searchFocus: FocusState<Bool>.Binding
    private let groups: [[Pane]]
    private let selectedCategory: String?
    private let matches: [SettingsSearchIndex.Hit]
    private let label: (Pane, Bool) -> Row
    private var page: SettingsNavigation.Page { navigation.page }

    public init(navigation: Binding<SettingsNavigation>, searchFocus: FocusState<Bool>.Binding,
                groups: [[Pane]], selectedCategory: String?, matches: [SettingsSearchIndex.Hit],
                @ViewBuilder label: @escaping (Pane, Bool) -> Row) {
        _navigation = navigation
        self.searchFocus = searchFocus
        self.groups = groups
        self.selectedCategory = selectedCategory
        self.matches = matches
        self.label = label
    }

    public var body: some View {
        let matching = Set(matches.map(\.category))
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Button { searchFocus.wrappedValue = true } label: { Image(systemName: "magnifyingglass") }
                    .buttonStyle(.plain).foregroundStyle(.secondary)
                    .keyboardShortcut("f", modifiers: .command)
                    .accessibilityLabel("Search Settings")
                TextField("Search Settings", text: Binding(get: { page.query }, set: { navigation.search($0) }))
                    .textFieldStyle(.plain)
                    .focused(searchFocus)
                    .onExitCommand { navigation.clearSearch() }
                    .onSubmit {
                        if let hit = matches.first(where: { page.scope == nil || page.scope == $0.category }) {
                            navigation.showResult(in: hit.pane, target: hit.title)
                        }
                    }
                if page.searching {
                    Button {
                        navigation.clearSearch()
                        searchFocus.wrappedValue = true
                    } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                        .keyboardShortcut(.cancelAction)
                        .accessibilityLabel("Clear text")
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(.primary.opacity(0.07), in: Capsule())
            .padding(.horizontal, 10)
            .padding(.top, 12)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if page.searching {
                            Button { navigation.filter(nil) } label: {
                                Label("All Settings", systemImage: "magnifyingglass")
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                                    .background(selectedCategory == nil ? Color.primary.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selectedCategory == nil ? .isSelected : [])
                        }
                        ForEach(groups.indices, id: \.self) { index in
                            let panes = groups[index].filter { !page.searching || matching.contains($0.id) }
                            if !panes.isEmpty {
                                VStack(spacing: 0) {
                                    ForEach(panes) { pane in
                                        sidebarRow(pane).id(pane.id)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
                .onChange(of: selectedCategory, initial: true) { _, category in
                    if let category { proxy.scrollTo(category) }
                }
            }
        }
    }

    private func sidebarRow(_ pane: Pane) -> some View {
        let selected = selectedCategory == pane.id
        return Button {
            if page.searching {
                navigation.filter(pane.id)
            } else {
                searchFocus.wrappedValue = false
                navigation.open(pane.id)
            }
        } label: {
            HStack(spacing: 9) {
                label(pane, selected)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .background(selected ? Color.primary.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
#endif
