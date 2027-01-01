#if os(macOS)
import SwiftUI

public struct WorkspaceToolRail<Tool: Identifiable, Item: View>: View {
    let tools: [Tool]
    let toolID: Tool.ID
    let title: (Tool) -> String
    let symbol: (Tool) -> String
    let animation: Animation?
    let show: (Tool.ID) -> Void
    let toolButton: (Tool) -> Item

    public init(tools: [Tool], selected: Tool.ID, title: @escaping (Tool) -> String,
                symbol: @escaping (Tool) -> String, animation: Animation? = .snappy,
                show: @escaping (Tool.ID) -> Void, @ViewBuilder button: @escaping (Tool) -> Item) {
        self.tools = tools
        toolID = selected
        self.title = title
        self.symbol = symbol
        self.animation = animation
        self.show = show
        toolButton = button
    }

    public var body: some View {
        GeometryReader { geometry in
            let available = tools
            let slots = max(1, Int((geometry.size.width + 6) / 32))
            let count = available.count <= slots ? available.count : max(1, slots - 1)
            let selected = available.firstIndex { $0.id == toolID } ?? 0
            let start = max(0, selected - count + 1)
            let visible = available.dropFirst(start).prefix(count)
            HStack(spacing: 6) {
                ForEach(visible) { toolButton($0) }
                if visible.count < available.count {
                    Menu {
                        ForEach(available.filter { candidate in !visible.contains { $0.id == candidate.id } }) { tool in
                            Button(title(tool), systemImage: symbol(tool)) { show(tool.id) }
                        }
                    } label: { Image(systemName: "ellipsis").frame(width: 26, height: 24) }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .accessibilityLabel("More Tools").help("More Tools")
                }
            }
            .animation(animation, value: toolID)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}
#endif
