import SwiftUI

/// The same descriptors drive sidebar groups, nested links, search and restored navigation.
public struct SettingsPane: SettingsDestination {
    public let id: String
    public let title: String
    public let symbol: String
    public let color: Color
    public let items: [String]
    public let children: [SettingsPane]

    public init(id: String, title: String, symbol: String, color: Color, items: [String] = [],
                children: [SettingsPane] = []) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.color = color
        self.items = items
        self.children = children
    }
}

public struct SettingsCatalog {
    public let groups: [[SettingsPane]]
    public let panes: [SettingsPane]
    public let index: SettingsSearchIndex
    private let categoryIDs: [String: String]

    public init(_ groups: [[SettingsPane]], aliases: [String: String] = [:]) {
        self.groups = groups
        let roots = groups.flatMap { $0 }
        index = SettingsSearchIndex(categories: roots, id: \.id, title: \.title, items: \.items,
                                    children: \.children, aliases: aliases)
        var ordered: [SettingsPane] = []
        var rootsByID: [String: String] = [:]
        func append(_ pane: SettingsPane, root: String) {
            ordered.append(pane)
            rootsByID[pane.id] = root
            for child in pane.children { append(child, root: root) }
        }
        for root in roots { append(root, root: root.id) }
        panes = ordered
        categoryIDs = rootsByID
    }

    public func category(for id: String) -> String? { categoryIDs[id] }

    public func navigation(restoring saved: String?, fallback: String) -> SettingsNavigation {
        let pane = saved.flatMap { categoryIDs[$0] == nil ? nil : $0 } ?? fallback
        let root = category(for: pane)
        return SettingsNavigation(pane: pane, parent: root == pane ? nil : root)
    }
}
