#if os(macOS)
import SwiftUI
import Testing
import VxWorkspace

// Independent client, with no web-engine or app models in its dependency graph.
@MainActor @Observable private final class Editor: WorkspaceSidebarWindow {
    var isSidebarDocked = true
    var sidebarWidth: CGFloat = 260
    var panelWidth: CGFloat = 300
    var isSidebarPeeking = false
    var isFullScreen = false
    var floatingSidebarResizeDelta: CGFloat = 0
    weak var nsWindow: NSWindow?
    var edge = WorkspaceEdge.left
    var revealing = false
    var text = "# A new note"
    func setSidebarDocked(_ docked: Bool) { isSidebarDocked = docked }
}

private struct EditorCanvas: View {
    @Bindable var editor: Editor
    var body: some View {
        WorkspaceCanvas(editor.workspaceLayout(at: editor.edge), revealing: $editor.revealing) { _ in
            TextEditor(text: $editor.text)
        } bar: { _, _ in Text("Notes") }
    }
}

@Test @MainActor func editorComposition() {
    let editor = Editor()
    for edge in WorkspaceEdge.allCases {
        editor.edge = edge
        for docked in [true, false] {
            editor.setSidebarDocked(docked)
            _ = WorkspaceColumns(editor, edge: edge) {
                Text("Notebooks")
            } content: {
                EditorCanvas(editor: editor)
            } panel: {
                Text("Outline")
            }.overlay(alignment: edge == .right ? .trailing : .leading) {
                WorkspaceSidebar(editor, edge: edge) { Text("Notebooks") }
            }
            #expect(editor.workspaceLayout(at: edge).docked == docked)
            #expect(editor.workspaceLayout(at: edge).panelOpen == false)
        }
    }
    editor.floatingSidebarResizeDelta = 1200
    #expect(editor.floatingSidebarWidth == editor.sidebarRange.upperBound)
}

@Test @MainActor func restoresSidebarAfterInitialWindowMeasurement() async throws {
    _ = NSApplication.shared
    let editor = Editor()
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1080, height: 700),
                          styleMask: .borderless, backing: .buffered, defer: false)
    editor.nsWindow = window
    let columns = WorkspaceColumns(editor, edge: .left) {
        Text("Notebooks")
    } content: {
        EditorCanvas(editor: editor)
    } panel: {
        Text("Outline")
    }
    // The hosting controller can give the split its minimum width before it
    // receives the window size. The saved width must apply without a toggle.
    window.contentViewController = NSHostingController(rootView: columns)
    window.setContentSize(NSSize(width: 1080, height: 700))
    let content = try #require(window.contentView)
    func findSplit(_ view: NSView) -> WorkspaceSplitView? {
        if let split = view as? WorkspaceSplitView { return split }
        for child in view.subviews {
            if let split = findSplit(child) { return split }
        }
        return nil
    }
    for _ in 0..<50 {
        content.layoutSubtreeIfNeeded()
        if let sidebar = findSplit(content)?.arrangedSubviews.first,
           abs(sidebar.frame.width - editor.sidebarWidth) < 1 { return }
        try await Task.sleep(for: .milliseconds(20))
    }
    let sidebar = try #require(findSplit(content)?.arrangedSubviews.first)
    #expect(abs(sidebar.frame.width - editor.sidebarWidth) < 1)
}
#endif
