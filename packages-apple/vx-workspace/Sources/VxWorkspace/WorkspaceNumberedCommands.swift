#if os(macOS)
import SwiftUI

/// Number keys follow the focused scene and the order displayed by its sidebar.
public struct WorkspaceNumberedSelection {
    public let titles: [String]
    private let select: @MainActor (Int) -> Void

    public init(_ titles: [String], select: @escaping @MainActor (Int) -> Void) {
        self.titles = Array(titles.prefix(9))
        self.select = select
    }

    @MainActor public func activate(_ index: Int) {
        guard titles.indices.contains(index) else { return }
        select(index)
    }
}

public extension FocusedValues {
    @Entry var workspaceNumberedItems: WorkspaceNumberedSelection?
}

public struct WorkspaceNumberedCommands: Commands {
    @FocusedValue(\.workspaceNumberedItems) private var items
    private let spaces: WorkspaceNumberedSelection
    private let spacesOnCommand: Bool
    private let showItems: Bool
    private let create: () -> Void

    public init(spaces: WorkspaceNumberedSelection, spacesOnCommand: Bool,
                showItems: Bool, create: @escaping () -> Void) {
        self.spaces = spaces
        self.spacesOnCommand = spacesOnCommand
        self.showItems = showItems
        self.create = create
    }

    @ViewBuilder private func entries(_ selection: WorkspaceNumberedSelection, command: Bool) -> some View {
        ForEach(selection.titles.indices, id: \.self) { index in
            Button(selection.titles[index]) { selection.activate(index) }
                .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: command ? .command : .control)
        }
    }

    public var body: some Commands {
        CommandMenu("Spaces") {
            Button("New Space…", action: create)
            Divider()
            entries(spaces, command: spacesOnCommand)
        }
        if showItems {
            CommandMenu("Tabs") {
                if let items, !items.titles.isEmpty {
                    entries(items, command: !spacesOnCommand)
                } else {
                    Button("No Tabs") {}.disabled(true)
                }
            }
        }
    }
}
#endif
