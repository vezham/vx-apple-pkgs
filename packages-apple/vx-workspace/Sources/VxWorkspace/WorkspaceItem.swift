import SwiftUI
import VxUI

public struct WorkspaceItem: View {
    let label: String
    let icon: String
    var count: Int?
    let active: Bool
    var tab = false
    var action: () -> Void
    @State private var hovering = false

    public init(label: String, icon: String, count: Int? = nil, active: Bool,
                tab: Bool = false, action: @escaping () -> Void) {
        self.label = label
        self.icon = icon
        self.count = count
        self.active = active
        self.tab = tab
        self.action = action
    }

    private var height: CGFloat {
        #if os(iOS)
        44
        #else
        33
        #endif
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                VxIcon(icon).frame(width: 18)
                Text(label).lineLimit(1)
                if !tab { Spacer(minLength: 0) }
                if let count { Text(count.formatted()).monospacedDigit().foregroundStyle(.secondary) }
            }
            .padding(.horizontal, 10).frame(minHeight: height)
            .fontWeight(active ? .semibold : .regular)
            .background(.primary.opacity(active ? 0.12 : hovering ? 0.065 : 0), in: .rect(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { hovering = $0 }.help(label)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
