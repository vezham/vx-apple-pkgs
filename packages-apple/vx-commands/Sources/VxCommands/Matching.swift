import Foundation

public enum MatchQuality: Double, Comparable, Sendable {
    case none = 0
    case substring = 0.35
    case wordPrefix = 0.6
    case hostPrefix = 1.0

    public static func < (l: Self, r: Self) -> Bool { l.rawValue < r.rawValue }
}

public enum CommandMatcher {
    /// For things with no URL (commands): prefix of the title, any word, or any keyword.
    public static func titleQuality(query: String, title: String, keywords: [String] = []) -> MatchQuality {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return .none }
        let t = title.lowercased()
        if t.hasPrefix(q) { return .hostPrefix }
        let words = (t + " " + keywords.joined(separator: " ").lowercased())
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        let tokens = q.split(separator: " ")
        if tokens.allSatisfy({ tok in words.contains(where: { $0.hasPrefix(tok) }) }) { return .wordPrefix }
        return .none
    }

}
