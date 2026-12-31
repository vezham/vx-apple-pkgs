import SwiftUI

/// SwiftUI evaluates a menu's builder when constructing its parent. Keep
/// expensive lookups in the menu's own view body.
public struct DeferredMenuContent<Content: View>: View {
    private let content: () -> Content

    public init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    public var body: some View { content() }
}
