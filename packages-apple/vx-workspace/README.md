# VxWorkspace

A SwiftUI workspace for macOS 26 and iOS 26, with AppKit controls on macOS. Add the `VxWorkspace` product from `vx-apple-pkgs`. The product depends on `VxUI`, `VxCommands` and `VxSync`. The host supplies its own document types, sync schema and storage location.

## Editor workspaces

On macOS use `WorkspaceEditor` for a single SwiftUI scene with docked and hover-revealed bars on all four edges. Provide a `WorkspaceCollection` model with a stable ID, name, icon and tint. Supply collection selection, search, create actions and the four view builders for the collection menu, sidebar rows, horizontal tabs and editor. Give each tab a view ID matching its selection. The menu receives a Boolean indicating a horizontal layout.

Pass a `WorkspaceCollectionNavigation` to `WorkspaceEditor`. The overview precedes the user’s collections and has a nil ID. Swipe over a side column or the selector in a horizontal bar to change collections. The tab strip keeps its horizontal scrolling. Use the focused `workspaceCollectionActions` to route keyboard commands. To allow reordering, supply `move` and set `fixedPrefix` to the count of permanent leading items.

For touch, attach `workspaceCollectionSwipes` only to the expanded sidebar’s collection rows. Compact screens retain native Back and row swipe actions.

The editor uses the host app's defaults for `sidebar.position`, `sidebar.docked`, `sidebar.width`, `glass` and `sidebar.tinted`. Select the edge and docking behavior with `VxSettings.SettingsTabLayout` and `VxSettings.SettingsSidebarBehavior`. A host with per-window preferences can compose the lower-level controls below.

On iOS put `WorkspaceMobileEditor` inside a `VxPostureReader`. The host supplies its compact navigation and keeps document selection above both layouts. The wide editor respects the system safe area and shares the `sidebar.docked` preference. Web content using `WorkspaceMobileSidebar` directly can continue to extend under the bars.

## Spaces and split editors

Use a stable ID for the first Space and persist a `WorkspaceLibrary` with the app’s content for each Space. Validate a decoded library with `isValid` before reading its active content. Keep a copy of the previous library when converting a single collection to Spaces.

For optional folder sync, conform the app’s content to `WorkspaceContent`. Supply `records()` to `VxSync.WorkspaceFolderSync`, apply incoming records to a copy of the library and save that copy before replacing the live state. Use distinct namespaces for each app and separate sample data from personal data. The active Space, focused editor and split layout stay on the device.

Use `WorkspaceSplitEditor` with the selected Space’s split and a stable ID for each editable item. In a narrow window the editor shows one pane with a picker and retains the arrangement for the wider window. On iPhone and iPad attach `workspacePaneToolbar` to each editor so only the active pane contributes actions to the shared navigation bar. Mac editors can keep their own controls inside each pane.

## Shared controls and copies

Use `WorkspaceStore` for local saves, recovery copies and optional folder sync. Bind the host’s collection editing UI to `WorkspaceGroup` and use `WorkspaceCollectionPicker` for selection. `WorkspaceNumberedCommands` routes shortcuts for the first nine items to the focused window. In VxSettings, use `WorkspaceSettings` to advertise only the pages and actions the app supports.

Use `WorkspaceCopyReview` to preview a one-time JSON export. Resolve the selected Space by ID and construct a `WorkspaceSpaceCopy` from an explicit export model. Count only the included items. Omit private fields, deleted records and other Spaces. Return nil if the Space no longer exists. Sharing is unavailable for empty copies. The recipient gets a snapshot and receives no later edits.

## Quick Open

Present `WorkspaceQuickOpen` with an ordered array of `WorkspaceDestination` values. Their stable IDs identify actions independently of display titles. Later registrations replace the action and metadata for an ID in place. `WorkspaceQuickOpenIndex` searches titles and subtitles. Apps with custom async ranking can render `WorkspaceCommandResults` with their own header and row, and retain their keyboard and context menu handlers.

## Custom window composition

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

- Use `WorkspaceSpacePicker` for filtering, keyboard selection and naming a new Space. The current ID can also be a stable enum value for a smart view, folder or list. Set `itemName` to match the host app. `WorkspaceSpaceMenu` forwards rename, icon, theme, manage and delete actions. The app supplies its model, permission checks and confirmation UI. Route Manage to the appropriate `VxSettings` destination.
- Use `WorkspaceToolsPanel` for an optional inspector and `WorkspaceCommandPalette` for a window or pane-relative command panel. Use `WorkspaceCommandField` for focus, inline completions, keyboard navigation, submission and cancellation. Provide tools, results, shortcuts and any contextual paste action. The host validates the pasteboard when the menu opens and again before acting. Native window buttons and hover tracking come from `VxUI`.
- Bind `WorkspaceSpaceForm` to a draft name and supply the icon control. The form validates the name and handles Return and Escape. Supply additional fields, a footer or an extra validation condition as needed. Save the draft only from the create callback.
- Adopt `WorkspaceSpaceNavigation` on the window model. Connect a per-window `WorkspaceSpaceSwipe` to the change and end callbacks of `HorizontalSwipeArea`. Render the content and a read-only neighbor preview in `WorkspaceSpacePages`. Call `reset()` on disappearance. The [swipe tests](Tests/VxWorkspaceTests/SpaceSwipeTests.swift) show a notebook model.
- `WorkspaceTabStrip` computes a destination and row offsets from measured frames. Supply stable row IDs, including one ID per split group. The host owns gestures, drag cancellation, item eligibility and applying a reorder.
- `WorkspaceSplit` stores a nested tree of UUIDs and ratios. `WorkspacePanes` renders the panes with adjustable dividers. Pass drag points and the content frame in the same top-left coordinate space to `drop`. The returned preview is local to the content. Check app-specific restrictions in `allow` and commit the drop only when the gesture succeeds.
- `WorkspaceSidebar` watches the live pointer and holds a transient sidebar during menus, drags or editing. Use `holdOpen` for active drafts. `WorkspaceCanvas` accepts `popoverOpen` and `dragging` for equivalent horizontal behavior. Its gutter applies to both the content and the floating bar. Pass the live full-screen state so the canvas can detect when the pointer returns from the system title bar.

Run `pnpm nx run vx-workspace-apple:test-swift` from the package repository.

## Adaptive mobile windows

WorkspaceAdaptiveLayout selects the wide layout when the host detects a vertical bar or an iPad is in landscape. A keyboard should leave the selected layout unchanged. Supply the native display state on a folding device. WorkspaceMobileSidebar handles transitions between docked and floating presentation. WorkspaceMobileSplit takes the app's items and a view builder for each pane. Keep the editor or WebKit session in the app so a presentation change does not recreate user data.

## Desktop navigation and tools

WorkspaceRecentPicker and WorkspaceRecentCycle support temporary selection, cycling in both directions and returning to the originating item. WorkspaceToolRegistry manages stable tool order and command visibility. The app supplies the tool views and persists its own preferences. Use WorkspaceToolRail to display the active tools. WorkspaceDrag, WorkspaceDragPreview and WorkspaceRowFrames handle positioning and scrolling. Validate a drop and mutate the app's records in the host.
