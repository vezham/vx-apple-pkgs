#if os(macOS)
import SwiftUI

/// Membership and the version share a consistent layout. Apps supply optional build
/// metadata, an update link and their own sections without linking an updater here.
public struct SettingsAppPage<Card: View, Header: View, Updates: View, Details: View>: View {
    private let card: () -> Card
    private let header: () -> Header
    private let updates: () -> Updates
    private let details: () -> Details

    public init(@ViewBuilder card: @escaping () -> Card,
                @ViewBuilder header: @escaping () -> Header = { EmptyView() },
                @ViewBuilder updates: @escaping () -> Updates = { EmptyView() },
                @ViewBuilder details: @escaping () -> Details) {
        self.card = card
        self.header = header
        self.updates = updates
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
