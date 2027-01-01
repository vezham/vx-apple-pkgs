#if os(macOS)
import SwiftUI

/// Search, keyboard navigation and creation. The host owns the Space model and commands.
public struct WorkspaceSpacePicker<Item: Identifiable, Icon: View, Marker: View>: View where Item.ID: Sendable {
    let spaces: [Item]
    let currentID: Item.ID
    let canCreate: Bool
    let itemName: String
    let name: (Item) -> String
    let shortcut: (Item) -> String?
    let newShortcut: String?
    let newSymbol: String
    let select: (Item) -> Void
    let create: (String) -> Void
    let dismiss: () -> Void
    let icon: (Item) -> Icon
    let newMarker: () -> Marker

    public init(_ spaces: [Item], currentID: Item.ID, canCreate: Bool = true,
                itemName: String = "Space", name: @escaping (Item) -> String,
                shortcut: @escaping (Item) -> String? = { _ in nil }, newShortcut: String? = nil,
                newSymbol: String = "rectangle.stack.badge.plus", select: @escaping (Item) -> Void,
                create: @escaping (String) -> Void, dismiss: @escaping () -> Void,
                @ViewBuilder icon: @escaping (Item) -> Icon,
                @ViewBuilder newMarker: @escaping () -> Marker = { EmptyView() }) {
        self.spaces = spaces
        self.currentID = currentID
        self.canCreate = canCreate
        self.itemName = itemName
        self.name = name
        self.shortcut = shortcut
        self.newShortcut = newShortcut
        self.newSymbol = newSymbol
        self.select = select
        self.create = create
        self.dismiss = dismiss
        self.icon = icon
        self.newMarker = newMarker
    }

    @State private var filter = ""
    @State private var highlighted: Choice?
    @FocusState private var searching: Bool

    private enum Choice: Hashable {
        case space(Item.ID), newSpace
    }

    private var term: String { filter.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var selection: Choice { highlighted ?? .space(currentID) }

    private var choices: [Choice] {
        let query = term
        var result = spaces.compactMap { item -> Choice? in
            query.isEmpty || name(item).localizedStandardContains(query) ? .space(item.id) : nil
        }
        guard canCreate else { return result }
        if query.isEmpty || !spaces.contains(where: { name($0).localizedCaseInsensitiveCompare(query) == .orderedSame }) {
            result.append(.newSpace)
        }
        return result
    }

    public var body: some View {
        let items = choices
        let rows = items.prefix { if case .space = $0 { true } else { false } }
        VStack(spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(!canCreate ? "Filter \(itemName)s…" : "Filter or create…", text: $filter)
                    .textFieldStyle(.plain)
                    .accessibilityLabel("Filter \(itemName)s")
                    .focused($searching)
                    .onSubmit { activate(selection) }
                    .onKeyPress(.upArrow, phases: [.down, .repeat]) { _ in move(-1); return .handled }
                    .onKeyPress(.downArrow, phases: [.down, .repeat]) { _ in move(1); return .handled }
                    .onExitCommand {
                        if filter.isEmpty { dismiss() }
                        else { filter = "" }
                    }
                if !filter.isEmpty {
                    Button { filter = ""; searching = true } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Clear filter")
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(.primary.opacity(0.07), in: .rect(cornerRadius: 12))

            if !rows.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(rows, id: \.self) { choice in
                                if case .space(let id) = choice, let space = spaces.first(where: { $0.id == id }) {
                                    row(choice, title: name(space), current: space.id == currentID,
                                        shortcut: shortcut(space)) {
                                        icon(space)
                                    }
                                }
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: CGFloat(min(rows.count, 9)) * 28)
                    .onChange(of: selection, initial: true) { _, value in proxy.scrollTo(value) }
                }
            }
            if items.isEmpty {
                Text("No matching \(itemName)s").foregroundStyle(.secondary).padding(.vertical, 8)
            }
            if items.contains(.newSpace) {
                if !rows.isEmpty { Divider() }
                row(.newSpace, title: term.isEmpty ? "New \(itemName)…" : "New \(itemName) “\(term)”",
                    shortcut: newShortcut) {
                    Image(systemName: newSymbol)
                }
                .background { newMarker() }
            }
        }
        .buttonStyle(.plain)
        .font(.system(size: 13))
        .padding(6)
        .frame(width: 228)
        .onAppear { searching = true }
        .onChange(of: filter) { highlighted = term.isEmpty ? nil : choices.first }
    }

    private func row(_ choice: Choice, title: String, current: Bool = false, shortcut: String? = nil,
                     @ViewBuilder icon: () -> some View) -> some View {
        let selected = selection == choice
        return Button { activate(choice) } label: {
            HStack(spacing: 7) {
                icon().frame(width: 17).accessibilityHidden(true)
                Text(verbatim: title).lineLimit(1)
                Spacer(minLength: 0)
                if current { Image(systemName: "checkmark").fontWeight(.semibold) }
                if let shortcut { Text(shortcut).font(.system(size: 12)).opacity(0.7).fixedSize() }
            }
            .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : .primary)
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(selected ? Color(nsColor: .selectedContentBackgroundColor) : .clear, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityAddTraits(current ? .isSelected : [])
        .onHover { if $0 { highlighted = choice } }
    }

    private func move(_ step: Int) {
        let items = choices
        guard !items.isEmpty else { return }
        let current = items.firstIndex(of: selection) ?? 0
        highlighted = items[(current + step + items.count) % items.count]
    }

    private func activate(_ choice: Choice) {
        guard choices.contains(choice) else { return }
        dismiss()
        switch choice {
        case .space(let id):
            if let space = spaces.first(where: { $0.id == id }) { select(space) }
        case .newSpace: create(term)
        }
    }
}
#endif
