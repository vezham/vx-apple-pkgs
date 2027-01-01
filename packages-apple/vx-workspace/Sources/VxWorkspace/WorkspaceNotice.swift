#if os(macOS)
import SwiftUI

public extension View {
    /// Keep a notice clickable when the pointer leaves a floating bar for a notice action.
    func workspaceNoticeClearance(bottom: CGFloat, sidebar: CGFloat, onRight: Bool) -> some View {
        modifier(WorkspaceNoticeClearance(requested: CGSize(width: sidebar, height: bottom), onRight: onRight))
    }
}

private struct WorkspaceNoticeClearance: ViewModifier {
    let requested: CGSize
    let onRight: Bool
    @State private var hovering = false
    @State private var held: CGSize = .zero

    private struct Target: Equatable {
        let size: CGSize
        let hovering: Bool
    }

    func body(content: Content) -> some View {
        content
            .onHover { hovering = $0 }
            .padding(.bottom, max(requested.height, held.height))
            .padding(onRight ? .trailing : .leading, max(requested.width, held.width))
            .task(id: Target(size: requested, hovering: hovering)) {
                if requested.height < held.height || requested.width < held.width {
                    // Keep the hit target still as the bar retracts, including the gap
                    // between the two views. A new hover cancels the pending return.
                    guard !hovering else { return }
                    do { try await Task.sleep(for: .milliseconds(450)) }
                    catch { return }
                }
                held = requested
            }
    }
}
#endif
