import SwiftUI
import VxUI

#if os(macOS)
/// Smart views and user collections share a picker without manufacturing IDs or changing stored data.
public struct WorkspaceScope<ID: Hashable & Sendable>: Identifiable {
    public let id: ID
    public let title: String
    public let symbol: String

    public init(id: ID, title: String, symbol: String) {
        self.id = id
        self.title = title
        self.symbol = symbol
    }
}

public struct WorkspaceCollectionPicker<ID: Hashable & Sendable>: View {
    var scopes: [WorkspaceScope<ID>]
    var current: ID
    @Binding var presented: Bool
    let select: (ID) -> Void
    let create: (String) -> Void
    let edit: (() -> Void)?
    let remove: (() -> Void)?
    let position: String
    let glass: Bool
    let kind: String
    let shortcut: String?
    @State private var hovering = false

    public init(kind: String, position: String, glass: Bool, shortcut: String? = nil,
                scopes: [WorkspaceScope<ID>], current: ID, presented: Binding<Bool>,
                select: @escaping (ID) -> Void, create: @escaping (String) -> Void,
                edit: (() -> Void)? = nil, remove: (() -> Void)? = nil) {
        self.kind = kind
        self.position = position
        self.glass = glass
        self.shortcut = shortcut
        self.scopes = scopes
        self.current = current
        _presented = presented
        self.select = select
        self.create = create
        self.edit = edit
        self.remove = remove
    }

    public var body: some View {
        let item = scopes.first { $0.id == current } ?? scopes.first
        let active = hovering || presented
        Button { presented = true } label: {
            HStack(spacing: 7) {
                VxIcon(item?.symbol ?? "folder").frame(width: 17)
                Text(verbatim: item?.title ?? kind).lineLimit(1)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(active ? .primary : .secondary)
            .padding(.horizontal, 10)
            .frame(maxWidth: 128, minHeight: 32)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(glass && active ? .regular.interactive() : .identity, in: .capsule)
        .onHover { hovering = $0 }
        .help("Change \(kind)")
        .accessibilityLabel("Change \(kind)")
        .accessibilityValue(Text(verbatim: item?.title ?? kind))
        .popover(isPresented: $presented, arrowEdge: position == "top" ? .bottom : .top) {
            VStack(spacing: 0) {
                WorkspaceSpacePicker(scopes, currentID: current, itemName: kind, name: { $0.title },
                                     newShortcut: shortcut,
                                     select: { select($0.id) }, create: create,
                                     dismiss: { presented = false }) { VxIcon($0.symbol) }
                if let edit {
                    Divider()
                    HStack {
                        Button("Edit \(kind)…", systemImage: "pencil") { presented = false; edit() }
                        Spacer()
                        if let remove {
                            Button("Delete \(kind)…", systemImage: "trash", role: .destructive) {
                                presented = false
                                remove()
                            }.labelStyle(.iconOnly).help("Delete \(kind)…")
                        }
                    }
                    .buttonStyle(.borderless).padding(.horizontal, 15).frame(width: 228, height: 36)
                }
            }
        }
        .onChange(of: current) { presented = false }
        .onDisappear { presented = false }
    }
}
#endif
