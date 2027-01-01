import SwiftUI
import VxUI

public struct WorkspaceGroup: WorkspaceCollection, Codable, Equatable, Sendable {
    public var id = UUID()
    public var name: String
    public var icon: String
    public var color: Int = 0
    public static let palette: [Color] = [Color(red: 0.91, green: 0.61, blue: 0.035),
                                          .blue, .green, .orange, .red, .purple, .pink, .teal, .indigo, .brown]

    public init(id: UUID = UUID(), name: String, icon: String, color: Int = 0) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
    }

    public var tint: Color { Self.palette.indices.contains(color) ? Self.palette[color] : .accentColor }
}

public extension Array where Element == WorkspaceGroup {
    /// The first collection is the permanent destination for new and recovered items.
    mutating func moveCollection(_ id: UUID, to target: UUID) {
        guard id != target, let from = firstIndex(where: { $0.id == id }), from > 0,
              let to = firstIndex(where: { $0.id == target }), to > 0 else { return }
        let item = remove(at: from)
        insert(item, at: to)
    }
}

public struct WorkspaceGroupEditor: View {
    let title: String
    @State var draft: WorkspaceGroup
    var save: (WorkspaceGroup) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var picking = false
    @FocusState private var editing: Bool

    public init(title: String, draft: WorkspaceGroup, save: @escaping (WorkspaceGroup) -> Void) {
        self.title = title
        _draft = State(initialValue: draft)
        self.save = save
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Button { picking = true } label: {
                    VxIcon(draft.icon).font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(.white).frame(width: 76, height: 76)
                        .background(draft.tint.gradient, in: Circle())
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "pencil.circle.fill").font(.title2).symbolRenderingMode(.palette)
                                .foregroundStyle(.primary, .background)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Change icon")
                .popover(isPresented: $picking) {
                    VxIconPicker(current: draft.icon, resetLabel: "Reset", canReset: false) { icon in
                        if let icon { draft.icon = VxIcon(icon).value }
                        picking = false
                    }.padding()
                }
                TextField("Name", text: $draft.name).textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.center).font(.title3.bold()).focused($editing)
                    .onSubmit(submit)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                    ForEach(WorkspaceGroup.palette.indices, id: \.self) { index in
                        let color = WorkspaceGroup.palette[index]
                        Button {
                            draft.color = index
                        } label: {
                            Circle().fill(color).frame(width: 30, height: 30)
                                .overlay { if draft.color == index { Image(systemName: "checkmark").bold().foregroundStyle(.white) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(["Gold", "Blue", "Green", "Orange", "Red", "Purple", "Pink", "Teal", "Indigo", "Brown"][index])
                        .accessibilityAddTraits(draft.color == index ? .isSelected : [])
                    }
                }
            }
            .padding(28).frame(maxWidth: 350)
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: submit).disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear { editing = true }
        #if os(macOS)
        .frame(width: 360, height: 348)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }

    private func submit() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !draft.name.isEmpty else { return }
        save(draft)
        dismiss()
    }
}
