#if os(iOS)
import SwiftUI

// MARK: - Space switch cascade

/// A tab row or card arriving because the space changed: it slides over from the side the new space
/// sits on, each one a beat after the last. Rows that appear for any other reason, like scrolling
/// into view, just appear.
private struct SpaceCascade: ViewModifier {
    let index: Int
    let distance: CGFloat
    let forward: Bool
    @State private var arrived: Bool

    init(index: Int, distance: CGFloat, forward: Bool?, switchedAt: Date?) {
        self.index = index
        self.distance = distance
        self.forward = forward ?? true
        let justSwitched = switchedAt.map { Date().timeIntervalSince($0) < 0.3 } ?? false
        _arrived = State(initialValue: !justSwitched)
    }

    func body(content: Content) -> some View {
        content
            .offset(x: arrived || VxMotion.system().reduced ? 0 : (forward ? distance : -distance))
            .opacity(arrived ? 1 : 0)
            .onAppear {
                guard !arrived else { return }
                withAnimation(VxMotion.system().spring.delay(Double(min(index, 8)) * 0.04)) { arrived = true }
            }
    }
}

/// The outgoing list leaves toward the side away from the new space.
public extension AnyTransition {
    @MainActor static func spaceListChange(forward: Bool) -> AnyTransition {
        guard !VxMotion.system().reduced else { return .opacity }
        return .asymmetric(insertion: .identity,
                           removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity))
    }
}

public extension View {
    func vxCascade(index: Int, distance: CGFloat, forward: Bool?, switchedAt: Date?) -> some View {
        modifier(SpaceCascade(index: index, distance: distance, forward: forward, switchedAt: switchedAt))
    }
}
#endif
