import SwiftUI

#if os(macOS)
public struct SettingsHistoryControls: ToolbarContent {
    @Binding private var navigation: SettingsNavigation

    public init(navigation: Binding<SettingsNavigation>) {
        _navigation = navigation
    }

    public var body: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button { navigation.back() } label: { Label("Back", systemImage: "chevron.left") }
                .disabled(!navigation.canGoBack)
                .keyboardShortcut("[", modifiers: .command)
                .help("Back")
            Button { navigation.forward() } label: { Label("Forward", systemImage: "chevron.right") }
                .disabled(!navigation.canGoForward)
                .keyboardShortcut("]", modifiers: .command)
                .help("Forward")
        }
    }
}
#endif

public struct SettingsSearchResults: View {
    @Binding private var navigation: SettingsNavigation
    private let results: [SettingsSearchIndex.Hit]
    private let title: String

    public init(navigation: Binding<SettingsNavigation>, results: [SettingsSearchIndex.Hit], title: String) {
        _navigation = navigation
        self.results = results
        self.title = title
    }

    public var body: some View {
        if results.isEmpty {
            ContentUnavailableView.search(text: navigation.page.query)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.headline)
                    Text(results.count == 1 ? "1 result" : "\(results.count) results")
                        .font(.caption).foregroundStyle(.secondary).padding(.bottom, 12)
                    ForEach(results) { hit in
                        Button {
                            navigation.showResult(in: hit.pane, target: hit.title)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(hit.path).font(.caption).foregroundStyle(.secondary)
                                Text(hit.title)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 7)
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        Divider()
                    }
                }.padding(20)
            }.accessibilityLabel("Settings search results")
        }
    }
}
