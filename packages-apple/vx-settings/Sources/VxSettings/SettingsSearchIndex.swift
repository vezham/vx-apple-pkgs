import Foundation

/// Index immutable pane labels and aliases once, keeping the app's display order.
public struct SettingsSearchIndex: Sendable {
    public struct Hit: Identifiable, Sendable {
        public let pane: String
        public let category: String
        public let path: String
        public let title: String
        public var id: String { pane + "/" + title }
    }

    private let entries: [(hit: Hit, text: String)]

    public init<Pane>(categories: [Pane], id: KeyPath<Pane, String>, title: KeyPath<Pane, String>,
                      items: KeyPath<Pane, [String]>, children: KeyPath<Pane, [Pane]>,
                      aliases: [String: String] = [:]) {
        var index: [(Hit, String)] = []
        func append(_ pane: Pane, category: String, ancestors: [String]) {
            let heading = pane[keyPath: title]
            let path = (ancestors + [heading]).joined(separator: " › ")
            var seen: Set<String> = []
            for label in [heading] + pane[keyPath: items] where seen.insert(label).inserted {
                let hit = Hit(pane: pane[keyPath: id], category: category, path: path, title: label)
                index.append((hit, [path, label, aliases[label] ?? ""].joined(separator: " ")))
            }
            for child in pane[keyPath: children] {
                append(child, category: category, ancestors: ancestors + [heading])
            }
        }
        for root in categories { append(root, category: root[keyPath: id], ancestors: []) }
        entries = index
    }

    public func matches(_ query: String) -> [Hit] {
        let terms = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !terms.isEmpty else { return [] }
        return entries.compactMap { entry in
            terms.allSatisfy { entry.text.localizedCaseInsensitiveContains($0) } ? entry.hit : nil
        }
    }
}
