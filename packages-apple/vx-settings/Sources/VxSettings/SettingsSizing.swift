import SwiftUI

#if os(macOS)
/// Keep the settings window usable on displays shorter than its preferred height.
public struct SettingsWindowSize {
    public let minimum: CGSize
    public let ideal: CGSize
    public let verticalMargin: CGFloat

    public init(minimum: CGSize = CGSize(width: 880, height: 680),
                ideal: CGSize = CGSize(width: 900, height: 710), verticalMargin: CGFloat = 52) {
        self.minimum = minimum
        self.ideal = ideal
        self.verticalMargin = verticalMargin
    }

    public func minimumHeight(visibleHeight: CGFloat?) -> CGFloat {
        guard let visibleHeight else { return minimum.height }
        return min(minimum.height, max(0, visibleHeight - verticalMargin))
    }
}

public extension View {
    func settingsWindowSize(_ size: SettingsWindowSize = .init()) -> some View {
        frame(minWidth: size.minimum.width, idealWidth: size.ideal.width,
              minHeight: size.minimumHeight(visibleHeight: NSScreen.main?.visibleFrame.height),
              idealHeight: size.ideal.height)
    }
}
#endif

public extension View {
    /// For standalone scrolling panes that grow to their content up to a height limit.
    func settingsPaneHeight(maximum: CGFloat = 640) -> some View {
        modifier(SettingsPaneHeight(maximum: maximum))
    }
}

private struct SettingsPaneHeight: ViewModifier {
    let maximum: CGFloat
    @State private var height: CGFloat?

    func body(content: Content) -> some View {
        content
            // Insets change during window resizing and would feed back into the next resize.
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height.rounded(.up) } action: { _, h in
                let next = min(max(h, 120), maximum)
                if abs(next - (height ?? 0)) > 1 { height = next }
            }
            .frame(height: height ?? min(420, maximum))
    }
}
