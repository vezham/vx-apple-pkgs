#if os(iOS)
import SwiftUI

public enum Posture: Equatable, Sendable {
    /// Outer 5.4" display, or any compact-width iPhone: phone layout with bottom bar.
    case folded
    /// Inner 7.6" display (fully or partially open), or any regular-width device: sidebar layout.
    case unfolded
}

private struct PostureKey: EnvironmentKey {
    static let defaultValue: Posture = .folded
}

public extension EnvironmentValues {
    var posture: Posture {
        get { self[PostureKey.self] }
        set { self[PostureKey.self] = newValue }
    }
}

/// Publishes a `Posture` from the size classes alone, so the layout changes in step with the display.
public struct VxPostureReader<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    private let preferred: Posture?
    private let content: (Posture) -> Content

    public init(preferred: Posture? = nil, @ViewBuilder content: @escaping (Posture) -> Content) {
        self.preferred = preferred
        self.content = content
    }

    private var posture: Posture {
        if let preferred { return preferred }
        // A big iPhone on its side is regular width too, but it's still a phone: it's short.
        return sizeClass == .regular && verticalSizeClass != .compact ? .unfolded : .folded
    }

    public var body: some View {
        content(posture)
            .environment(\.posture, posture)
            // Swap layouts outright. Cross-fading them left two layouts on screen at once, both
            // holding the same web view while the scene moved displays, and the page could come
            // up blank with dead controls after unfolding.
            .transaction(value: posture) { t in
                t.animation = nil
                t.disablesAnimations = true
            }
    }
}

// MARK: - Vertical bar ("gutter toolbar") helpers

// NO_DUO_SDK covers older build SDKs. Runtime checks also let the same binary run on iOS 26.

public extension View {
    /// Unfolded layout: keep the sidebar toggle + plus in the system vertical bar, never in overflow.
    @ViewBuilder func duoVerticalBarPrefersOurItems() -> some View {
        #if NO_DUO_SDK || compiler(<6.4.1)
        self
        #else
        if #available(iOS 27.1, *) {
            toolbarVerticalCompressionBehavior(.prefersToolbarItems)
        } else {
            self
        }
        #endif
    }

    /// Folded layout: we draw our own bottom bar, so switch the system vertical bar off.
    @ViewBuilder func duoDisableVerticalBar() -> some View {
        #if NO_DUO_SDK || compiler(<6.4.1)
        self
        #else
        if #available(iOS 27.1, *) {
            toolbarVerticalBehavior(.disabled)
        } else {
            self
        }
        #endif
    }
}

public extension ToolbarContent {
    /// Pin an item to the vertical bar and keep it out of the overflow menu.
    @ToolbarContentBuilder func duoPinnedToVerticalBar() -> some ToolbarContent {
        #if NO_DUO_SDK || compiler(<6.4.1)
        self
        #else
        if #available(iOS 27.1, *) {
            self.axisBehavior(.verticalPreferred).visibilityPriority(.high)
        } else {
            self
        }
        #endif
    }
}

public extension EnvironmentValues {
    /// Which edge the system put its vertical bar on (nil when there isn't one).
    var duoToolbarVerticalEdge: HorizontalEdge? {
        #if !NO_DUO_SDK && compiler(>=6.4.1)
        if #available(iOS 27.1, *) { return toolbarVerticalEdge }
        #endif
        return nil
    }
}
#endif
