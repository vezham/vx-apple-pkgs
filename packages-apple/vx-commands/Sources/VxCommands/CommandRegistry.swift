import Foundation

/// A command the command bar can run. The app decides what `id` does.
public struct CommandItem: Sendable, Hashable {
    public let id: String
    public let title: String
    public let subtitle: String?
    /// Extra words that should match ("tab", "remove"...).
    public let keywords: [String]

    public init(id: String, title: String, subtitle: String? = nil, keywords: [String] = []) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.keywords = keywords
    }
}

public struct CommandRegistry: Sendable {
    public private(set) var items: [CommandItem] = []

    public init(_ entries: [CommandItem] = []) {
        var positions = [String: Int]()
        for entry in entries {
            if let i = positions[entry.id] { items[i] = entry }
            else { positions[entry.id] = items.count; items.append(entry) }
        }
    }

    public mutating func register(_ item: CommandItem) {
        if let i = items.firstIndex(where: { $0.id == item.id }) { items[i] = item }
        else { items.append(item) }
    }

    public mutating func remove(_ id: String) { items.removeAll { $0.id == id } }

    public func suggestions(for query: String, limit: Int, recency: [String: Double] = [:])
    -> [(item: CommandItem, score: Double)] {
        guard limit > 0 else { return [] }
        var matches: [(item: CommandItem, score: Double)] = []
        for item in items {
            let q = CommandMatcher.titleQuality(query: query, title: item.title, keywords: item.keywords)
            guard q != .none else { continue }
            let weight = Self.frecencyFactor(recency[item.id] ?? 0)
            matches.append((item, q.rawValue * 0.9 * weight))
        }
        return Array(matches.sorted { $0.score > $1.score }.prefix(limit))
    }

    /// 0 visits -> 1.0; grows slowly so a site visited 200 times doesn't bury everything.
    public static func frecencyFactor(_ frecency: Double) -> Double {
        1.0 + log1p(max(0, frecency))
    }

    /// Seeds are capped below a site with ~2 typed visits (factor ≈ 2.6), so real history
    /// overtakes the bundled list quickly.
    public static func seedFactor(_ popularity: Double) -> Double {
        1.0 + min(max(popularity, 0), 1.3) * 1.2
    }

}
