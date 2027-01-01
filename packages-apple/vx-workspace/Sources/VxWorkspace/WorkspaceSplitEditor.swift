import SwiftUI

#if os(iOS)
private extension EnvironmentValues {
    @Entry var isActiveWorkspacePane = true
}

private struct WorkspacePaneToolbar<Tools: View>: ViewModifier {
    @Environment(\.isActiveWorkspacePane) private var active
    @ViewBuilder let tools: () -> Tools

    func body(content: Content) -> some View {
        content.toolbar { if active { tools() } }
    }
}

public extension View {
    /// A navigation bar is shared by the editors in a split. Only the focused
    /// editor contributes actions. A standalone editor always shows its tools.
    func workspacePaneToolbar<Tools: View>(@ViewBuilder _ tools: @escaping () -> Tools) -> some View {
        modifier(WorkspacePaneToolbar(tools: tools))
    }
}
#endif

/// A compact window shows the focused editor and keeps the full split for expansion.
public struct WorkspaceSplitEditor<Item: Identifiable, Page: View>: View where Item.ID == UUID {
    @Binding var split: WorkspaceSplit?
    let items: [Item]
    let selected: UUID?
    let title: (Item) -> String
    let select: (Item) -> Void
    let page: (Item) -> Page
    @AppStorage("panes.compact") private var compact = false
    @AppStorage("panes.focusedHeaderOnly") private var focusedOnly = false
    @AppStorage("panes.dividerGrip") private var grips = true
    @AppStorage("interface.glass") private var glass = true

    public init(split: Binding<WorkspaceSplit?>, items: [Item], selected: UUID?,
                title: @escaping (Item) -> String, select: @escaping (Item) -> Void,
                @ViewBuilder page: @escaping (Item) -> Page) {
        _split = split
        self.items = items
        self.selected = selected
        self.title = title
        self.select = select
        self.page = page
    }

    public var body: some View {
        if let split, split.tabs.count > 1,
           let first = items.first(where: { $0.id == split.tabs.first }) {
            let current = items.first { $0.id == selected && split.contains($0.id) } ?? first
            GeometryReader { geometry in
                if geometry.size.width < CGFloat(split.dimensions.columns) * 248 ||
                    geometry.size.height < CGFloat(split.dimensions.rows) * 210 {
                    VStack(spacing: 0) {
                        Picker("Active pane", selection: Binding(get: { current.id }, set: { id in
                            if let item = items.first(where: { $0.id == id }) { select(item) }
                        })) {
                            ForEach(items.filter { split.contains($0.id) }) { Text(title($0)).tag($0.id) }
                        }.pickerStyle(.segmented).padding(6)
                        pane(current, active: true)
                    }
                } else {
                    WorkspacePanes(split, items: items.filter { split.contains($0.id) },
                                   gutter: compact ? 5 : 9, showGrips: grips,
                                   resize: { self.split = split.resized(at: $0, by: $1) }) { item in
                        pane(item, active: item.id == current.id)
                    }
                }
            }
        }
    }

    private func pane(_ item: Item, active: Bool) -> some View {
        VStack(spacing: 0) {
            if !focusedOnly || active {
                HStack {
                    Button(title(item)) { select(item) }.buttonStyle(.plain)
                        .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Menu("Pane options", systemImage: "ellipsis.circle") {
                        Button("Equalize Panes") { split = split?.equalised() }
                        Button("Reverse Panes") { split = split?.reversed() }
                        Button("Exit Split View") { select(item); split = nil }
                    }.labelStyle(.iconOnly).fixedSize()
                    Button("Close Pane", systemImage: "xmark") {
                        let remaining = split?.replacing(item.id, with: nil)
                        if active, let other = items.first(where: { $0.id == remaining?.tabs.first }) { select(other) }
                        split = (remaining?.tabs.count ?? 0) > 1 ? remaining : nil
                    }.labelStyle(.iconOnly).buttonStyle(.plain)
                }
                .font(.callout).padding(.horizontal, 10).frame(height: compact ? 28 : 38)
                .background { if glass { Rectangle().fill(.thinMaterial) } }
                Divider()
            }
            page(item)
                #if os(iOS)
                .environment(\.isActiveWorkspacePane, active)
                #endif
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .simultaneousGesture(TapGesture().onEnded { if !active { select(item) } })
        }
        .clipShape(.rect(cornerRadius: compact ? 6 : 10))
        .overlay { RoundedRectangle(cornerRadius: compact ? 6 : 10).stroke(active ? Color.accentColor : .secondary.opacity(0.24)).allowsHitTesting(false) }
        .accessibilityElement(children: .contain).accessibilityIdentifier("workspace.pane")
    }
}

public struct WorkspaceSplitActions: View {
    let source: UUID?
    let target: UUID
    @Binding var split: WorkspaceSplit?

    public init(source: UUID?, target: UUID, split: Binding<WorkspaceSplit?>) {
        self.source = source
        self.target = target
        _split = split
    }

    public var body: some View {
        if let source, source != target {
            let layout = split ?? .pane(source)
            if !layout.contains(target) {
                if let next = layout.splitting(source, with: target, on: .sideBySide) {
                    Button("Add Split View", systemImage: "rectangle.split.2x1") { split = next }
                }
                if let next = layout.splitting(source, with: target, on: .stacked) {
                    Button("Split Below", systemImage: "rectangle.split.1x2") { split = next }
                }
            }
        }
    }
}
