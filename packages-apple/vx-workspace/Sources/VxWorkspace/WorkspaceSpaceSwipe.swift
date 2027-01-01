#if os(macOS)
import SwiftUI

/// The host supplies the current selection and decides which spaces can be reached.
@MainActor
public protocol WorkspaceSpaceNavigation: AnyObject {
    associatedtype Item: AnyObject, Identifiable
    var selectedSpaceID: Item.ID { get }
    var canSwipeSpaces: Bool { get }
    var reduceSpaceMotion: Bool { get }
    func adjacentSpace(_ step: Int) -> Item?
    func selectSpace(_ space: Item)
}

/// Only the two sidebar pages move. The host keeps its header, footer and editor stationary.
@MainActor
public struct WorkspaceSpacePages<Window: WorkspaceSpaceNavigation, Content: View, Preview: View>: View {
    private let window: Window
    private let swipe: WorkspaceSpaceSwipe<Window>
    private let content: Content
    private let preview: (Window.Item) -> Preview

    public init(window: Window, swipe: WorkspaceSpaceSwipe<Window>,
                @ViewBuilder content: () -> Content,
                @ViewBuilder preview: @escaping (Window.Item) -> Preview) {
        self.window = window
        self.swipe = swipe
        self.content = content()
        self.preview = preview
    }

    public var body: some View {
        let active = swipe.source == window.selectedSpaceID && !window.reduceSpaceMotion
        ZStack(alignment: .topLeading) {
            content
                .geometryGroup()
                .offset(x: active ? swipe.offset : 0)
            if active, let neighbor = swipe.neighbor {
                preview(neighbor)
                    .id(neighbor.id)
                    .geometryGroup()
                    .offset(x: CGFloat(swipe.direction) * swipe.width + swipe.offset)
                    .transition(.identity)
            }
        }
        .clipped()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { swipe.width = $0 }
    }
}

@MainActor @Observable
public final class WorkspaceSpaceSwipe<Window: WorkspaceSpaceNavigation> {
    public init() {}

    public var width: CGFloat = 0
    private(set) var source: Window.Item.ID?
    private(set) var neighbor: Window.Item?
    private(set) var direction = 0
    private(set) var offset: CGFloat = 0
    private var settlement: UUID?
    private var commitOnSettle = false

    public func track(_ translation: CGFloat, in window: Window) {
        // A second flick may begin before the previous page has come to rest.
        if settlement != nil { finish(in: window) }
        guard width > 0, window.canSwipeSpaces else { return }
        if source == nil {
            source = window.selectedSpaceID
        }
        guard source == window.selectedSpaceID else { return }
        update(translation, in: window)
    }

    private func update(_ translation: CGFloat, in window: Window) {
        let step = translation < 0 ? 1 : -1
        if step != direction {
            direction = step
            neighbor = window.adjacentSpace(step)
        }
        if neighbor != nil {
            offset = min(width, max(-width, translation))
        } else {
            // At either end, pull against increasing resistance.
            let limit = width * 0.12
            offset = translation * limit / (abs(translation) + limit)
        }
    }

    public func release(_ translation: CGFloat, velocity: CGFloat, cancelled: Bool, in window: Window) {
        guard let source else { return }
        guard settlement == nil, window.selectedSpaceID == source, width > 0 else { reset(); return }
        update(translation, in: window)
        let forwardVelocity = -CGFloat(direction) * velocity
        let projected = abs(translation) + min(width / 2, max(-width / 2, forwardVelocity * 0.18))
        commitOnSettle = !cancelled && neighbor != nil && abs(translation) >= 10 && projected >= width / 3
        let end = commitOnSettle ? -CGFloat(direction) * width : 0
        guard !window.reduceSpaceMotion, abs(offset - end) > 0.5 else { finish(in: window); return }
        let token = UUID()
        settlement = token
        withAnimation(.smooth(duration: 0.2), completionCriteria: .removed) {
            offset = end
        } completion: { [weak self, weak window] in
            guard let self, let window, settlement == token else { return }
            finish(in: window)
        }
    }

    private func finish(in window: Window) {
        let destination = commitOnSettle && window.canSwipeSpaces && source == window.selectedSpaceID
            && neighbor === window.adjacentSpace(direction) ? neighbor : nil
        reset()
        if let destination { window.selectSpace(destination) }
    }

    public func reset() {
        settlement = nil
        commitOnSettle = false
        source = nil
        neighbor = nil
        offset = 0
        direction = 0
    }
}
#endif
