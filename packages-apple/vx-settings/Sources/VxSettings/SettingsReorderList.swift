#if os(macOS)
import SwiftUI

public struct SettingsReorderList<Item: Identifiable, Row: View>: View {
    let spaces: [Item]
    let move: (IndexSet, Int) -> Void
    let row: (Item, @escaping (CGFloat) -> Void, @escaping () -> Void) -> Row
    let rowHeight: CGFloat
    let animation: Animation?

    public init(_ items: [Item], rowHeight: CGFloat = 44, animation: Animation? = .snappy,
                move: @escaping (IndexSet, Int) -> Void,
                @ViewBuilder row: @escaping (Item, @escaping (CGFloat) -> Void, @escaping () -> Void) -> Row) {
        self.spaces = items
        self.rowHeight = max(rowHeight, 1)
        self.animation = animation
        self.move = move
        self.row = row
    }

    /// The space being dragged by its handle, how far it has moved, and the slot it would drop into.
    @State private var dragging: Item.ID?
    @State private var dragOffset: CGFloat = 0
    @State private var target: Int?

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(spaces.enumerated()), id: \.element.id) { i, space in
                let lifted = dragging == space.id
                row(space, { drag(space.id, from: i, by: $0, count: spaces.count) }, { drop(from: i) })
                    .padding(.horizontal, 12)
                    .frame(height: rowHeight)
                    .background {
                        if lifted {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(.background)
                                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                        }
                    }
                    .offset(y: lifted ? dragOffset : shift(for: i))
                    .zIndex(lifted ? 1 : 0)
            }
        }
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.04), in: .rect(cornerRadius: 12, style: .continuous))
    }

    /// How far a row slides to make room for the dragged one.
    private func shift(for i: Int) -> CGFloat {
        guard let id = dragging, let target, let from = spaces.firstIndex(where: { $0.id == id })
        else { return 0 }
        if from < target, i > from, i <= target { return -rowHeight }
        if target < from, i >= target, i < from { return rowHeight }
        return 0
    }

    private func drag(_ id: Item.ID, from: Int, by y: CGFloat, count: Int) {
        if dragging == nil { dragging = id }
        dragOffset = y
        let next = max(0, min(count - 1, from + Int((y / rowHeight).rounded())))
        if next != target { withAnimation(animation) { target = next } }
    }

    private func drop(from: Int) {
        let to = target ?? from
        // Settle the lifted row into its slot, then reorder without animation so nothing jumps.
        withAnimation(animation) { dragOffset = CGFloat(to - from) * rowHeight }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) {
                if to != from { move([from], to > from ? to + 1 : to) }
                dragging = nil
                dragOffset = 0
                target = nil
            }
        }
    }
}

public struct SettingsDragHandle: View {
    let onDrag: (CGFloat) -> Void
    let onDrop: () -> Void

    public init(onDrag: @escaping (CGFloat) -> Void, onDrop: @escaping () -> Void) {
        self.onDrag = onDrag
        self.onDrop = onDrop
    }

    public var body: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 11))
            .foregroundStyle(.tertiary)
            .frame(width: 16, height: 26)
            .contentShape(.rect)
            .help("Drag to reorder")
            .accessibilityHidden(true)
            .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .onChanged { onDrag($0.translation.height) }
                .onEnded { _ in onDrop() })
    }
}
#endif
