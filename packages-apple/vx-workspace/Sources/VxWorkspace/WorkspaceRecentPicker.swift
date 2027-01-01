#if os(macOS)
import SwiftUI

public struct WorkspaceRecentPicker<Item: Identifiable, Row: View>: View {
    let title: String
    let tabs: [Item]
    let currentID: Item.ID?
    @Binding var selected: Item.ID?
    let cancel: () -> Void
    let choose: (Item.ID) -> Void
    let row: (Item) -> Row
    @FocusState private var pickerFocused: Bool

    public init(_ title: String, items: [Item], currentID: Item.ID?, selected: Binding<Item.ID?>,
                cancel: @escaping () -> Void, choose: @escaping (Item.ID) -> Void,
                @ViewBuilder row: @escaping (Item) -> Row) {
        self.title = title
        self.tabs = items
        self.currentID = currentID
        _selected = selected
        self.cancel = cancel
        self.choose = choose
        self.row = row
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)

            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(tabs) { tab in
                            row(tab)
                        }
                    }
                }
                .frame(height: min(360, max(0, CGFloat(tabs.count) * 70 - 4)))
                .focusable()
                .focused($pickerFocused)
                .onMoveCommand { direction in
                    if direction == .up { moveSelection(by: -1) }
                    if direction == .down { moveSelection(by: 1) }
                }
                .onChange(of: selected) { _, id in
                    if let id { scroll.scrollTo(id) }
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { cancel() }
                    .keyboardShortcut(.cancelAction)
                Button("Switch") { if let selected { choose(selected) } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selected == nil)
            }
        }
        .padding(20)
        .frame(width: 480)
        .onAppear {
            selected = tabs.first(where: { $0.id != currentID })?.id ?? tabs.first?.id
            pickerFocused = true
        }
    }

    private func moveSelection(by step: Int) {
        guard !tabs.isEmpty else { return }
        let position = tabs.firstIndex { $0.id == selected } ?? 0
        selected = tabs[(position + step + tabs.count) % tabs.count].id
    }

}
#endif
