import SwiftUI
import VxUI

public struct WorkspaceSpaceEditor: View {
    @State private var draft: WorkspaceSpace
    @Environment(\.dismiss) private var dismiss
    private let adding: Bool
    private let save: (WorkspaceSpace) -> Void

    public init(space: WorkspaceSpace, adding: Bool, save: @escaping (WorkspaceSpace) -> Void) {
        _draft = State(initialValue: space)
        self.adding = adding
        self.save = save
    }

    public var body: some View {
        #if os(macOS)
        if adding {
            WorkspaceSpaceForm(name: $draft.name, details: "Keep projects and personal work separate.",
                               create: submit, cancel: { dismiss() }) {
                WorkspaceSpaceIcon(space: $draft)
            } fields: {
                fields.padding(.horizontal, 20)
            }.frame(width: 420, height: 500)
        } else {
            form.frame(width: 390, height: 330)
        }
        #else
        form
        #endif
    }

    private var form: some View {
        NavigationStack {
            Form {
                HStack {
                    WorkspaceSpaceIcon(space: $draft)
                    TextField("Space name", text: $draft.name).onSubmit(submit)
                }
                fields
            }.formStyle(.grouped)
                .navigationTitle(adding ? "New Space" : "Edit Space")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(adding ? "Create Space" : "Save", action: submit)
                            .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
        }
    }

    @ViewBuilder private var fields: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5)) {
            ForEach(WorkspaceSpace.palette.indices, id: \.self) { i in
                Button { draft.color = i } label: {
                    Circle().fill(WorkspaceSpace.palette[i]).frame(width: 26, height: 26)
                        .overlay { if draft.color == i { Image(systemName: "checkmark").bold().foregroundStyle(.white) } }
                }.buttonStyle(.plain).accessibilityLabel("Theme color \(i + 1)")
            }
        }
        Picker("Appearance", selection: $draft.appearance) {
            Text("Use app setting").tag("")
            Text("Light").tag("light")
            Text("Dark").tag("dark")
        }
    }

    private func submit() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !draft.name.isEmpty else { return }
        save(draft)
        dismiss()
    }
}

public struct WorkspaceSpaceIcon: View {
    @Binding var space: WorkspaceSpace
    @State private var showing = false
    public init(space: Binding<WorkspaceSpace>) { _space = space }

    public var body: some View {
        Button { showing = true } label: {
            VxIcon(space.icon).foregroundStyle(space.tint).frame(width: 26, height: 26)
                .background(.primary.opacity(0.06), in: .rect(cornerRadius: 6))
        }.buttonStyle(.plain).accessibilityLabel("Change Space icon")
            .popover(isPresented: $showing) {
                VxIconPicker(current: space.icon, resetLabel: "Use default icon") { icon in
                    space.icon = icon.map { VxIcon($0).value } ?? "circle.fill"
                    showing = false
                }.padding()
            }
    }
}
