import SwiftUI

/// The overview precedes the user collections. A smart filter can be active in its place.
@MainActor
public struct WorkspaceCollectionNavigation<Collection: WorkspaceCollection> {
    let collections: [Collection]
    let current: Collection.ID?
    let overview: String
    let includesOverview: Bool
    let select: (Collection.ID?) -> Void

    public init(_ collections: [Collection], current: Collection.ID?, overview: String, includesOverview: Bool = true,
                select: @escaping (Collection.ID?) -> Void) {
        self.collections = collections
        self.current = current
        self.overview = overview
        self.includesOverview = includesOverview
        self.select = select
    }

    var order: [Collection.ID?] { (includesOverview ? [nil] : []) + collections.map(\.id) }

    func step(_ delta: Int) {
        let ids = order
        guard let index = ids.firstIndex(of: current), ids.indices.contains(index + delta) else { return }
        select(ids[index + delta])
    }
}

#if os(iOS)
import UIKit

/// Decline vertical movement before the recognizer takes over a button or scrolling list.
private struct CollectionPan: UIGestureRecognizerRepresentable {
    var step: (Int) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return false }
            // A slow drag or a delayed first sample can have zero instantaneous
            // velocity. Use its displacement for the same axis test as release.
            let delta = pan.translation(in: pan.view)
            return abs(delta.x) > 2 * abs(delta.y)
        }

        func gestureRecognizer(_ gesture: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        guard pan.state == .ended else { return }
        let delta = pan.translation(in: pan.view)
        guard abs(delta.x) >= 48, abs(delta.x) > 2 * abs(delta.y) else { return }
        step(delta.x < 0 ? 1 : -1)
    }
}

public extension View {
    /// Attach only to the expanded sidebar. Leave compact row actions and edge navigation native.
    func workspaceCollectionSwipes<C>(_ navigation: WorkspaceCollectionNavigation<C>,
                                      title: String, identifier: String = "workspace.collections") -> some View {
        contentShape(Rectangle())
            .gesture(CollectionPan(step: navigation.step))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
            .accessibilityValue(title)
            .accessibilityAdjustableAction { direction in
                navigation.step(direction == .increment ? 1 : -1)
            }
    }
}
#endif

#if os(macOS)
/// Keep object identity stable until the page settles, including a swipe out of the overview.
@MainActor
final class EditorPages<Key: Hashable>: WorkspaceSpaceNavigation {
    final class Page: Identifiable {
        let id: Key?
        init(_ id: Key?) { self.id = id }
    }
    var pages: [Page] = []
    var selectedSpaceID: Key?
    var reduceSpaceMotion = false
    var select: ((Key?) -> Void)?
    var canSwipeSpaces: Bool { pages.count > 1 && select != nil }

    func adjacentSpace(_ step: Int) -> Page? {
        guard let i = pages.firstIndex(where: { $0.id == selectedSpaceID }),
              pages.indices.contains(i + step) else { return nil }
        return pages[i + step]
    }

    func selectSpace(_ space: Page) {
        selectedSpaceID = space.id
        select?(space.id)
    }
}

public struct WorkspaceCollectionActions {
    public let step: @MainActor (Int) -> Void
    public let hasPrevious: Bool
    public let hasNext: Bool
}

public extension FocusedValues {
    @Entry var workspaceCollectionActions: WorkspaceCollectionActions?
}
#endif
