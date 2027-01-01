import Foundation

/// Stable ordering for host-provided tools, including dynamically registered panels.
public struct WorkspaceToolRegistry<Tool: Identifiable> where Tool.ID == String {
    public private(set) var items: [Tool] = []
    public private(set) var sidebar: [String]
    public private(set) var disabled: Set<String>
    public private(set) var hiddenCommands: Set<String>

    public init(sidebar: [String] = [], disabled: Set<String> = [], hiddenCommands: Set<String> = []) {
        self.sidebar = sidebar
        self.disabled = disabled
        self.hiddenCommands = hiddenCommands
    }

    public mutating func register(_ tool: Tool) {
        if let i = items.firstIndex(where: { $0.id == tool.id }) { items[i] = tool }
        else { items.append(tool) }
    }

    public mutating func unregister(where matches: (Tool) -> Bool) { items.removeAll(where: matches) }
    public mutating func setEnabled(_ id: String, _ on: Bool) {
        if on { disabled.remove(id) } else { disabled.insert(id) }
    }
    public mutating func setShowsCommands(_ id: String, _ on: Bool) {
        if on { hiddenCommands.remove(id) } else { hiddenCommands.insert(id) }
    }
    public mutating func toggleSidebar(_ id: String) {
        if let i = sidebar.firstIndex(of: id) { sidebar.remove(at: i) } else { sidebar.append(id) }
    }
    public func commands<Command>(in tools: [Tool], build: (Tool) -> [Command]) -> [(tool: Tool, command: Command)] {
        tools.filter { !disabled.contains($0.id) && !hiddenCommands.contains($0.id) }
             .flatMap { tool in build(tool).map { (tool: tool, command: $0) } }
    }
}
