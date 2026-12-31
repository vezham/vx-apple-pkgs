#if os(macOS)
import SwiftUI

/// Keeps the palette over the selected pane when editing a split, or centres it in the window.
/// The panel receives the height available for results beneath its search field.
public struct WorkspaceCommandPalette<Panel: View>: View {
    let anchor: ((CGRect) -> CGRect)?
    let compact: Bool
    let fieldHeight: CGFloat
    let dismiss: () -> Void
    let panel: (CGFloat) -> Panel

    public init(anchor: ((CGRect) -> CGRect)? = nil, compact: Bool = false, fieldHeight: CGFloat = 56,
                dismiss: @escaping () -> Void, @ViewBuilder panel: @escaping (CGFloat) -> Panel) {
        self.anchor = anchor
        self.compact = compact
        self.fieldHeight = fieldHeight
        self.dismiss = dismiss
        self.panel = panel
    }

    public var body: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.18)
                .contentShape(.rect)
                .onTapGesture { dismiss() }

            if let anchor {
                GeometryReader { proxy in
                    let window = CGRect(origin: .zero, size: proxy.size)
                    let pane = anchor(window)
                    let width = max(0, min(640, window.width - 24, max(272, pane.width - 24)))
                    let left = max(12, min(pane.midX - width / 2, window.maxX - width - 12))
                    let inset = max(compact ? 32.0 : 40.0, min(90, pane.height * 0.1))
                    let top = max(12, min(pane.minY + inset, window.maxY - 160))
                    let available = max(84, min(pane.maxY, window.maxY) - top - fieldHeight - 16)
                    panel(min(420, available))
                        .frame(width: width)
                        .offset(x: left, y: top)
                }
            } else {
                panel(420)
                    .padding(.top, 96)
                    .padding(.horizontal, 40)
            }
        }
    }
}

/// Retains the previous tool as the inspector animates closed.
public struct WorkspaceToolsPanel<ID: Equatable, Tool: View>: View {
    @State private var lastTool: ID
    let selection: ID?
    let onLeft: Bool
    let gutter: CGFloat
    let tool: (ID) -> Tool

    public init(selection: ID?, fallback: ID, onLeft: Bool, gutter: CGFloat = 6,
                @ViewBuilder tool: @escaping (ID) -> Tool) {
        self.selection = selection
        self.onLeft = onLeft
        self.gutter = gutter
        self.tool = tool
        _lastTool = State(initialValue: selection ?? fallback)
    }

    public var body: some View {
        tool(selection ?? lastTool)
            .frame(minWidth: 0, maxWidth: .infinity)
            .padding(.vertical, gutter)
            .padding(onLeft ? .leading : .trailing, gutter)
            .onChange(of: selection) { _, new in if let new { lastTool = new } }
    }
}
#endif
