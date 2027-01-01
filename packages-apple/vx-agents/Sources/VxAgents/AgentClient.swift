#if os(macOS)
import Foundation

public enum AgentClient: String, CaseIterable, Identifiable {
    case claude = "Claude Code", codex = "Codex", cursor = "Cursor"
    public var id: String { rawValue }
    public func hint(for name: String) -> String {
        switch self {
        case .claude: "Run the copied command in Terminal."
        case .codex: "Add or update the \(name) entry in ~/.codex/config.toml, then restart Codex."
        case .cursor: "Merge the \(name) entry into ~/.cursor/mcp.json, then restart Cursor."
        }
    }

    /// Values come from the host's validated local server configuration.
    public func setupText(name: String, endpoint: String, token: String) -> String {
        guard !name.isEmpty, name.allSatisfy({ $0.isLetter || $0.isNumber || "-_".contains($0) }),
              !token.isEmpty, token.allSatisfy({ $0.isLetter || $0.isNumber || "-_.=".contains($0) }),
              let url = URLComponents(string: endpoint), url.scheme == "http",
              url.host == "127.0.0.1", let port = url.port, (1...65535).contains(port),
              endpoint == "http://127.0.0.1:\(port)/mcp" else { return "" }
        return switch self {
        case .claude: "claude mcp add --scope user --transport http \(name) \(endpoint) --header \"Authorization: Bearer \(token)\""
        case .codex: """
            [mcp_servers.\(name)]
            url = "\(endpoint)"
            http_headers = { Authorization = "Bearer \(token)" }
            """
        case .cursor: """
            { "mcpServers": { "\(name)": {
                "url": "\(endpoint)",
                "headers": { "Authorization": "Bearer \(token)" } } } }
            """
        }
    }
}
#endif
