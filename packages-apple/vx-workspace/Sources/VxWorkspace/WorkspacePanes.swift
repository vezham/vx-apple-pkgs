import SwiftUI

/// Renders a nested layout. Only commit the ratio after a drag ends, keeping the app model
/// and any persistence or synchronisation work off the hot path.
public struct WorkspacePanes<Item: Identifiable, Pane: View>: View where Item.ID == UUID {
    let split: WorkspaceSplit
    let tabs: [Item]
    let dividerWidth: CGFloat
    let dividerGrip: Bool
    let resize: (Int, Double) -> Void
    let pane: (Item) -> Pane
    @GestureState private var drag: DividerDrag?

    public init(_ split: WorkspaceSplit, items: [Item], gutter: CGFloat = 8,
                showGrips: Bool = true, resize: @escaping (Int, Double) -> Void,
                @ViewBuilder pane: @escaping (Item) -> Pane) {
        self.split = split
        self.tabs = items
        self.dividerWidth = gutter
        self.dividerGrip = showGrips
        self.resize = resize
        self.pane = pane
    }

    private struct DividerDrag {
        let index: Int
        let delta: CGFloat
    }

    public var body: some View {
        GeometryReader { geometry in
            let layout = drag.map { split.resized(at: $0.index, by: $0.delta) } ?? split
            let placement = layout.placement(in: CGRect(origin: .zero, size: geometry.size), gutter: dividerWidth)
            ZStack(alignment: .topLeading) {
                ForEach(tabs) { tab in
                    if let rect = placement.panes[tab.id] {
                        pane(tab)
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                    }
                }
                ForEach(placement.dividers) { item in
                    divider(item)
                        .frame(width: item.rect.width, height: item.rect.height)
                        .position(x: item.rect.midX, y: item.rect.midY)
                }
                // At a resize limit the pointer can cross into a pane while still dragging.
                if let drag, let active = placement.dividers.first(where: { $0.id == drag.index }) {
                    Color.clear
                        .contentShape(Rectangle())
                        #if os(macOS)
                        .pointerStyle(active.horizontal ? .columnResize : .rowResize)
                        #endif
                        .accessibilityHidden(true)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    private func divider(_ item: WorkspaceSplit.DividerPlacement) -> some View {
        let horizontal = item.horizontal
        let index = item.id
        return Rectangle()
            .fill(.clear)
            .contentShape(Rectangle())
            .overlay {
                Capsule().fill(.secondary.opacity(dividerGrip ? 0.45 : 0))
                    .frame(width: horizontal ? 2 : 24, height: horizontal ? 24 : 2)
            }
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .updating($drag) { value, state, _ in
                    let distance = horizontal ? value.translation.width : value.translation.height
                    state = DividerDrag(index: index, delta: distance / item.length)
                }
                .onEnded { value in
                    let delta = horizontal ? value.translation.width : value.translation.height
                    resize(index, delta / item.length)
                })
            #if os(macOS)
            .pointerStyle(horizontal ? .columnResize : .rowResize)
            #endif
            .accessibilityLabel("Split Divider \(index + 1)")
            .accessibilityValue("\(Int(item.ratio * 100)) percent")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: resize(index, 0.05)
                case .decrement: resize(index, -0.05)
                @unknown default: break
                }
            }
    }
}
