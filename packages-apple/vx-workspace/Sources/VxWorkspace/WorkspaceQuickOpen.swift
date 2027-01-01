import SwiftUI
import VxCommands

public struct WorkspaceDestination: Identifiable {
    public let id: String
    public let title: String
    public let symbol: String
    public let subtitle: String?
    public let run: @MainActor () -> Void

    public init(_ id: String, _ title: String, _ symbol: String, subtitle: String? = nil, run: @escaping @MainActor () -> Void) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.subtitle = subtitle
        self.run = run
    }
}

/// Stable IDs replace earlier registrations without reordering the user's shortcuts.
public struct WorkspaceQuickOpenIndex {
    private let ordered: [WorkspaceDestination]
    private let byID: [String: WorkspaceDestination]
    private let commands: CommandRegistry

    public init(_ destinations: [WorkspaceDestination]) {
        var indices: [String: Int] = [:]
        var items: [WorkspaceDestination] = []
        for item in destinations {
            if let index = indices[item.id] { items[index] = item }
            else { indices[item.id] = items.count; items.append(item) }
        }
        ordered = items
        byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        commands = CommandRegistry(items.map {
            CommandItem(id: $0.id, title: $0.title, subtitle: $0.subtitle, keywords: [$0.subtitle ?? ""])
        })
    }

    public func matches(_ query: String, limit: Int = 20) -> [WorkspaceDestination] {
        guard limit > 0 else { return [] }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return Array(ordered.prefix(limit)) }
        return commands.suggestions(for: trimmed, limit: limit).compactMap { byID[$0.item.id] }
    }
}

/// A shared scroll host for static destinations and dynamically ranked app suggestions.
/// Preserve the identity of each result while keyboard navigation follows its current index.
public struct WorkspaceCommandResults<Item: Identifiable, Header: View, Row: View>: View {
    private let items: [Item]
    private let highlighted: Int?
    private let header: () -> Header
    private let row: (Int, Item) -> Row

    public init(_ items: [Item], highlighted: Int?, @ViewBuilder header: @escaping () -> Header = { EmptyView() },
                @ViewBuilder row: @escaping (Int, Item) -> Row) {
        self.items = items
        self.highlighted = highlighted
        self.header = header
        self.row = row
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 2) {
                    header()
                    ForEach(Array(items.enumerated()), id: \.element.id) { offset, item in
                        row(offset, item).id(offset)
                    }
                }.padding(8)
            }
            .onChange(of: highlighted) { _, index in
                if let index, items.indices.contains(index) { proxy.scrollTo(index) }
            }
        }
    }
}

public struct WorkspaceQuickOpen: View {
    private let catalog: WorkspaceQuickOpenIndex
    @State private var query = ""
    @State private var index = 0
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    public init(_ destinations: [WorkspaceDestination]) {
        catalog = WorkspaceQuickOpenIndex(destinations)
    }

    public var body: some View {
        let results = catalog.matches(query)
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                #if os(macOS)
                WorkspaceCommandField(placeholder: "Quick Open", onChange: { text, _ in
                    query = text
                    index = 0
                }, onMove: { delta in
                    index = WorkspaceRecentCycle.next(index, delta: delta, count: results.count)
                    return true
                }, onSubmit: { _ in
                    if results.indices.contains(index) { perform(results[index]) }
                }, onCancel: { dismiss() })
                .frame(height: 30)
                #else
                TextField("Quick Open", text: $query).focused($focused)
                    .onSubmit { if let result = results.first { perform(result) } }
                #endif
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .padding()
            Divider()
            WorkspaceCommandResults(results, highlighted: index) { offset, item in
                Button { perform(item) } label: {
                    HStack {
                        Image(systemName: item.symbol).frame(width: 24)
                        Text(item.title).lineLimit(1)
                        Spacer()
                        if let subtitle = item.subtitle { Text(subtitle).foregroundStyle(.secondary).lineLimit(1) }
                    }
                    .padding(10)
                    .background(index == offset ? Color.accentColor.opacity(0.17) : .clear, in: .rect(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .overlay { if results.isEmpty { ContentUnavailableView.search(text: query) } }
        }
        .onAppear { focused = true }
        #if os(macOS)
        .frame(width: 490, height: 360)
        #endif
    }

    private func perform(_ item: WorkspaceDestination) {
        dismiss()
        item.run()
    }
}
