#if os(iOS)
import SwiftUI

public enum WorkspaceMobileLayout {
    public static func sidebarEdge(opposite verticalBar: HorizontalEdge?) -> HorizontalEdge {
        verticalBar == .leading ? .trailing : .leading
    }
}

public struct WorkspaceAdaptiveLayout<Wide: View, Portrait: View>: View {
    let hasVerticalBar: Bool
    let wide: () -> Wide
    let portrait: () -> Portrait

    public init(hasVerticalBar: Bool, @ViewBuilder wide: @escaping () -> Wide,
                @ViewBuilder portrait: @escaping () -> Portrait) {
        self.hasVerticalBar = hasVerticalBar
        self.wide = wide
        self.portrait = portrait
    }

    @State private var isLandscape = false

    private var isWide: Bool {
        hasVerticalBar || (UIDevice.current.userInterfaceIdiom == .pad && isLandscape)
    }

    public var body: some View {
        Group {
            if isWide { wide() } else { portrait() }
        }
        // A keyboard can leave a portrait iPad wider than the remaining height.
        // Measure the window behind the keyboard so typing never swaps the web
        // view's host. Keep keyboard avoidance for the actual controls.
        .background {
            Color.clear
                .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { isLandscape = $0 }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .allowsHitTesting(false)
        }
        // Rotating swaps layouts outright, for the same reason PostureReader does.
        .transaction(value: isWide) { t in
            t.animation = nil
            t.disablesAnimations = true
        }
    }
}
#endif
