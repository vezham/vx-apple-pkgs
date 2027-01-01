#if os(macOS)
import Foundation
import Testing
@testable import VxWorkspace

@MainActor
struct SpaceSwipeTests {
    final class Page: Identifiable {
        let id: Int
        init(_ id: Int) { self.id = id }
    }

    final class Notebook: WorkspaceSpaceNavigation {
        var pages = [Page(0), Page(1), Page(2)]
        var selectedSpaceID = 1
        var canSwipeSpaces = true
        var reduceSpaceMotion = true
        func adjacentSpace(_ step: Int) -> Page? {
            pages.first { $0.id == selectedSpaceID + step }
        }
        func selectSpace(_ space: Page) { selectedSpaceID = space.id }
    }

    @Test func swipeFromOverviewAndBackWithoutWrapping() {
        let window = EditorPages<Int>()
        window.pages = [nil, 1, 2].map(EditorPages<Int>.Page.init)
        var selections: [Int?] = []
        window.select = { selections.append($0) }
        window.reduceSpaceMotion = true
        let swipe = WorkspaceSpaceSwipe<EditorPages<Int>>()
        swipe.width = 175
        for delta: CGFloat in [125, -125, -125, -125, 125, 125, 125] {
            swipe.track(delta, in: window)
            swipe.release(delta, velocity: 0, cancelled: false, in: window)
        }
        #expect(selections == [1, 2, 1, nil])
        swipe.track(-120, in: window)
        window.pages.remove(at: 1)
        swipe.release(-120, velocity: 0, cancelled: false, in: window)
        #expect(selections.count == 4)
    }

    @Test func reversalCancellationAndBounds() {
        let window = Notebook()
        let swipe = WorkspaceSpaceSwipe<Notebook>()
        swipe.width = 300
        swipe.track(-170, in: window)
        swipe.release(-170, velocity: 0, cancelled: true, in: window)
        #expect(window.selectedSpaceID == 1)
        swipe.track(-50, in: window)
        swipe.track(135, in: window)
        swipe.release(135, velocity: 0, cancelled: false, in: window)
        #expect(window.selectedSpaceID == 0)
        swipe.track(400, in: window)
        #expect(swipe.offset < 36)
        swipe.release(400, velocity: 0, cancelled: false, in: window)
        #expect(window.selectedSpaceID == 0)
        swipe.track(-30, in: window)
        swipe.release(-30, velocity: -900, cancelled: false, in: window)
        #expect(window.selectedSpaceID == 1)
    }

    @Test func staleGestureDoesNotOverwriteSelection() {
        let window = Notebook()
        let swipe = WorkspaceSpaceSwipe<Notebook>()
        swipe.width = 300
        swipe.track(-140, in: window)
        window.selectedSpaceID = 0
        swipe.release(-140, velocity: 0, cancelled: false, in: window)
        #expect(window.selectedSpaceID == 0)
        swipe.track(-140, in: window)
        window.canSwipeSpaces = false
        swipe.release(-140, velocity: 0, cancelled: false, in: window)
        #expect(window.selectedSpaceID == 0)
        #expect(swipe.source == nil)
    }
}
#endif
