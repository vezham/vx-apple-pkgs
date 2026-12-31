#if os(macOS)
import SwiftUI

/// Standard Space commands and a slot for app-specific actions. Deletion always goes
/// through the host so the app can confirm and choose a replacement Space.
public struct WorkspaceSpaceMenu<Actions: View>: View {
    let canDelete: Bool
    let changeIcon: () -> Void
    let rename: @MainActor () -> Void
    let editTheme: () -> Void
    let manage: () -> Void
    let delete: () -> Void
    let actions: Actions

    public init(canDelete: Bool, changeIcon: @escaping () -> Void, rename: @escaping @MainActor () -> Void,
                editTheme: @escaping () -> Void, manage: @escaping () -> Void, delete: @escaping () -> Void,
                @ViewBuilder actions: () -> Actions = { EmptyView() }) {
        self.canDelete = canDelete
        self.changeIcon = changeIcon
        self.rename = rename
        self.editTheme = editTheme
        self.manage = manage
        self.delete = delete
        self.actions = actions()
    }

    public var body: some View {
        Button("Change Space Icon…", systemImage: "face.smiling", action: changeIcon)
        Button("Rename Space…", systemImage: "pencil") {
            // Return keyboard focus to the window before the field requests it.
            DispatchQueue.main.async(execute: rename)
        }
        Button("Edit Theme Color…", systemImage: "paintpalette", action: editTheme)
        actions
        Button("Manage Spaces…", systemImage: "slider.horizontal.3", action: manage)
        Divider()
        Button("Delete Space", systemImage: "trash", role: .destructive, action: delete)
            .disabled(!canDelete)
    }
}
#endif
