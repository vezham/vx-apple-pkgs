# VxWorkspace

A SwiftUI and AppKit workspace for macOS 26. Add the `VxWorkspace` product from `vx-apple-pkgs`. The product uses `VxUI`. It has no browser model, document store, network client or lab server.

## Use an editor instead of a web page

Give each window its own `@Observable` object conforming to `WorkspaceSidebarWindow`. Store its current edge, docking state, widths and selected document there. Set `nsWindow` weakly from the hosting window so the hover tracker can check pointer position. Use `WorkspaceWindow` alone for a window without a floating sidebar.

```swift
WorkspaceColumns(editor, edge: editor.edge) {
    NotebookList(editor: editor)
} content: {
    EditorCanvas(editor: editor)
} panel: {
    Outline(editor: editor)
}
.overlay(alignment: editor.edge == .right ? .trailing : .leading) {
    WorkspaceSidebar(editor, edge: editor.edge) {
        NotebookList(editor: editor)
            .background(.regularMaterial)
    }
}
```

A content view such as `EditorCanvas` observes the same window model. Its tab strip receives the placement and whether it is floating. The text editor stays mounted as the strip appears and disappears.

```swift
WorkspaceCanvas(editor.workspaceLayout(at: editor.edge), revealing: $editor.revealing) { isCoveringContent in
    TextEditor(text: $editor.text)
} bar: { above, floating in
    NoteTabs(editor: editor, above: above, floating: floating)
}
```

The [editor test](Tests/VxWorkspaceTests/EditorTests.swift) compiles an independent consumer. The example list, outline and tabs belong to the consuming app. Each AppKit column has a separate SwiftUI root. Pass observable models to those roots explicitly. A right-side reversal or different window owner recreates the columns. Other layout changes preserve their identity.

## Integration points

- Use `WorkspaceSpacePicker` for filtering, keyboard selection and naming a new Space. `WorkspaceSpaceMenu` forwards rename, icon, theme, manage and delete actions. The app supplies its model, permission checks and confirmation UI. Route Manage to the appropriate `VxSettings` destination.
- Use `WorkspaceToolsPanel` for an optional inspector and `WorkspaceCommandPalette` for a window or pane-relative command panel. Provide the actual tools, field, command results and shortcuts. Native window buttons and hover tracking come from `VxUI`.
- `WorkspaceTabStrip` computes a destination and row offsets from measured frames. Supply stable row IDs, including one ID per split group. The host owns gestures, drag cancellation, item eligibility and applying a reorder.
- `WorkspaceSplit` stores a nested tree of UUIDs and ratios. `WorkspacePanes` renders the panes with adjustable dividers. Pass drag points and the content frame in the same top-left coordinate space to `drop`. The returned preview is local to the content. Check app-specific restrictions in `allow` and commit the drop only when the gesture succeeds.
- `WorkspaceSidebar` watches the live pointer and holds a transient sidebar during menus, drags or editing. Use `holdOpen` for active drafts. `WorkspaceCanvas` accepts `popoverOpen` and `dragging` for equivalent horizontal behavior.

Run `pnpm nx run vx-workspace-apple:test-swift` from the package repository.
