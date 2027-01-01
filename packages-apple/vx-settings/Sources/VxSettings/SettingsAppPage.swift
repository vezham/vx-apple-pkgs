#if os(macOS)
import SwiftUI

/// Membership and the version share a consistent layout. Apps supply optional build
/// metadata, an update link and About. Workspace or profile details follow About.
public struct SettingsAppPage<Card: View, Header: View, Updates: View, About: View, Details: View>: View {
    private let card: () -> Card
    private let header: () -> Header
    private let updates: () -> Updates
    private let about: () -> About
    private let details: () -> Details

    public init(@ViewBuilder card: @escaping () -> Card,
                @ViewBuilder header: @escaping () -> Header = { EmptyView() },
                @ViewBuilder updates: @escaping () -> Updates = { EmptyView() },
                @ViewBuilder about: @escaping () -> About = { EmptyView() },
                @ViewBuilder details: @escaping () -> Details) {
        self.card = card
        self.header = header
        self.updates = updates
        self.about = about
        self.details = details
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 0) {
            card().id("Membership card").padding([.leading, .top], 20)
            Form {
                Section {
                    header()
                    SettingsVersionRows()
                    updates()
                }
                about()
                details()
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .scrollEdgeEffectHidden(true, for: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .windowBackgroundColor).ignoresSafeArea())
    }
}
#endif
