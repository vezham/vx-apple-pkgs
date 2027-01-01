#if os(macOS)
import SwiftUI
import VxUI

/// Content column with one stable editor host and optional docked or hover-revealed tabs.
/// The bar receives (aboveContent, floating). Keep popovers and drags attached until they finish.
public struct WorkspaceCanvas<Content: View, Bar: View>: View {
    private let layout: WorkspaceLayout
    private let gutter: CGFloat
    private let glass: Bool
    private let fullScreen: Bool
    private let popoverOpen: Bool
    private let dragging: Bool
    @Binding private var revealing: Bool
    private let content: (Bool) -> Content
    private let bar: (Bool, Bool) -> Bar
    private var edge: WorkspaceEdge { layout.edge }
    private var isShowing: Bool { layout.floatingBar && (revealing || popoverOpen || dragging) }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var floatingBarHeight: CGFloat = 0
    @State private var tabBarAnchor = Anchor()
    private final class Anchor { weak var view: NSView? }

    public init(_ layout: WorkspaceLayout, revealing: Binding<Bool>, gutter: CGFloat = 6,
                glass: Bool = true, fullScreen: Bool = false, popoverOpen: Bool = false,
                dragging: Bool = false, @ViewBuilder content: @escaping (Bool) -> Content,
                @ViewBuilder bar: @escaping (Bool, Bool) -> Bar) {
        self.layout = layout
        self.gutter = gutter
        self.glass = glass
        self.fullScreen = fullScreen
        self.popoverOpen = popoverOpen
        self.dragging = dragging
        _revealing = revealing
        self.content = content
        self.bar = bar
    }

    public var body: some View {
        VStack(spacing: 0) {
            if edge == .top && layout.docked { bar(true, false) }
            content(isShowing)
            if edge == .bottom && layout.docked { bar(false, false) }
        }
        .overlay(alignment: edge == .top ? .top : .bottom) {
            if layout.floatingBar {
                VStack(spacing: 0) {
                    if isShowing {
                        bar(edge == .top, true)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { floatingBarHeight = $0 }
                            .background {
                                if glass && !reduceTransparency {
                                    // Keep text in the content underneath from showing through the strip.
                                    let shape = RoundedRectangle(cornerRadius: 10)
                                    shape.fill(Color(nsColor: .windowBackgroundColor))
                                        .overlay { Color.clear.glassEffect(.regular, in: shape) }
                                } else { Color(nsColor: .windowBackgroundColor) }
                            }
                    } else {
                        Color.clear.frame(height: 6).contentShape(Rectangle())
                    }
                }
                .background {
                    MacHoverArea(updateAnchor: { tabBarAnchor.view = $0 }) { inside in
                        revealing = inside || pointerInsideTabBar
                    }
                    .id(popoverOpen)
                    .id(fullScreen)
                }
                .onChange(of: popoverOpen) { _, open in
                    // AppKit can send the pointer exit to the popover instead of the bar.
                    if !open { revealing = pointerInsideTabBar }
                }
                .onChange(of: fullScreen) { revealing = false }
                // Active-app tracking stops without an exit if focus leaves the app over the strip.
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
                    revealing = false
                }
            }
        }
        .background {
            // The full-screen title bar can consume the strip's exit event.
            // Track the area below it without intercepting clicks in the content.
            if layout.floatingBar && edge == .top && fullScreen && floatingBarHeight > 0 {
                MacHoverArea { inside in
                    if inside { revealing = false }
                }
                .padding(.top, floatingBarHeight)
            }
        }
        .padding(.leading, layout.leadingInset ? gutter : 0)
        .padding(.trailing, layout.trailingInset ? gutter : 0)
        .onChange(of: edge) { revealing = false }
        .onChange(of: layout.docked) { revealing = false }
    }

    private var pointerInsideTabBar: Bool {
        guard let bar = tabBarAnchor.view, let window = bar.window else { return false }
        return bar.bounds.contains(bar.convert(window.mouseLocationOutsideOfEventStream, from: nil))
    }
}

#endif
