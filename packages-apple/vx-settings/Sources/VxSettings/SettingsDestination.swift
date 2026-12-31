import SwiftUI

/// A destination shared by an app's sidebar and its nested settings links.
public protocol SettingsDestination: Identifiable where ID == String {
    var title: String { get }
    var symbol: String { get }
    var color: Color { get }
}

public extension SettingsDestination {
    @MainActor
    var icon: some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 20, height: 20)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 5))
    }
}

public struct SettingsLinkSection<Pane: SettingsDestination>: View {
    private let pages: [Pane]
    private let open: (String) -> Void

    public init(pages: [Pane], open: @escaping (String) -> Void) {
        self.pages = pages
        self.open = open
    }

    public var body: some View {
        if !pages.isEmpty {
            Section {
                ForEach(pages) { page in
                    Button { open(page.id) } label: {
                        HStack(spacing: 9) {
                            page.icon.accessibilityHidden(true)
                            Text(page.title)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary).accessibilityHidden(true)
                        }
                        .frame(minHeight: 30)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
