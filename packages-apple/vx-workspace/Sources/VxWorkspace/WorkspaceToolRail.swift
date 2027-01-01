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
    let move: ((Tool.ID, Tool.ID) -> Void)?
    let fixedPrefix: Int
    @GestureState private var drag: (index: Int, delta: CGFloat)?
    private let stride: CGFloat = 32

    public init(tools: [Tool], selected: Tool.ID, title: @escaping (Tool) -> String,
                symbol: @escaping (Tool) -> String, animation: Animation? = .snappy,
                show: @escaping (Tool.ID) -> Void, fixedPrefix: Int = 0,
                move: ((Tool.ID, Tool.ID) -> Void)? = nil, @ViewBuilder button: @escaping (Tool) -> Item) {
        self.tools = tools
        toolID = selected
        self.title = title
        self.symbol = symbol
        self.animation = animation
        self.show = show
        toolButton = button
        self.fixedPrefix = fixedPrefix
        self.move = move
    }

    @ViewBuilder private func button(_ tool: Tool, visible: ArraySlice<Tool>) -> some View {
        if let move, let index = visible.firstIndex(where: { $0.id == tool.id }), index >= fixedPrefix {
            toolButton(tool)
                .offset(x: drag?.index == index ? drag?.delta ?? 0 : 0)
                .zIndex(drag?.index == index ? 1 : 0)
                // Recognize a drag before the moving button can also register a click.
                .highPriorityGesture(DragGesture(minimumDistance: 5, coordinateSpace: .global)
                    .updating($drag) { value, state, _ in
                        if abs(value.translation.height) < 24 { state = (index, value.translation.width) }
                        else { state = nil }
                    }
                    .onEnded { value in
                        let to = index + Int((value.translation.width / stride).rounded())
                        guard abs(value.translation.height) < 24, to != index, to >= fixedPrefix,
                              visible.indices.contains(to) else { return }
                        withAnimation(animation) { move(tool.id, visible[to].id) }
                    })
        } else {
            toolButton(tool)
        }
    }

    public var body: some View {
        GeometryReader { geometry in
            let available = tools
            let slots = max(1, Int((geometry.size.width + 6) / stride))
            let count = available.count <= slots ? available.count : max(1, slots - 1)
            let selected = available.firstIndex { $0.id == toolID } ?? 0
            let start = max(0, selected - count + 1)
            let visible = available.dropFirst(start).prefix(count)
            HStack(spacing: 6) {
                ForEach(visible) { button($0, visible: visible) }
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
