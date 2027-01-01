import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// An export-only snapshot. Each host must explicitly project its content before sharing.
public struct WorkspaceSpaceCopy<Content: Encodable & Sendable>: Encodable, Transferable {
    public let space: WorkspaceSpace
    public let content: Content
    public let itemCount: Int
    private enum CodingKeys: CodingKey { case space, content }

    public init(space: WorkspaceSpace, content: Content, itemCount: Int) {
        self.space = space
        self.content = content
        self.itemCount = itemCount
    }

    public func encoded() throws -> Data {
        guard itemCount > 0 else { throw CocoaError(.fileWriteUnknown) }
        return try JSONEncoder().encode(self)
    }

    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { try $0.encoded() }
    }
}

/// The copy and count come from the same snapshot. Additional content always starts off.
public struct WorkspaceCopyReview<Payload: Encodable & Sendable>: View {
    @Environment(\.dismiss) private var dismiss
    @State private var includeOptional = false
    private let itemName: String
    private let exclusion: String
    private let option: String?
    private let makeCopy: (Bool) -> WorkspaceSpaceCopy<Payload>?

    public init(itemName: String, exclusion: String, option: String? = nil,
                makeCopy: @escaping (Bool) -> WorkspaceSpaceCopy<Payload>?) {
        self.itemName = itemName
        self.exclusion = exclusion
        self.option = option
        self.makeCopy = makeCopy
    }

    public var body: some View {
        let include = option != nil && includeOptional
        let copy = makeCopy(include)
        VStack(alignment: .leading, spacing: 18) {
            Label("Send a Copy", systemImage: "square.and.arrow.up")
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
            if let copy {
                VStack(alignment: .leading, spacing: 6) {
                    Text(copy.space.name).font(.headline)
                    Text("\(itemName) included: \(copy.itemCount)")
                        .accessibilityIdentifier("workspace.copy.count")
                    if !include { Text(exclusion).foregroundStyle(.secondary) }
                }
                if let option {
                    Toggle(option, isOn: $includeOptional)
                        .accessibilityIdentifier("workspace.copy.include")
                }
                Text("Anyone who receives the JSON file can read and keep it. Changes you make later won’t be shared.")
                    .font(.callout).foregroundStyle(.secondary)
            } else {
                Text("This Space is no longer available.")
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if let copy, copy.itemCount > 0 {
                    ShareLink(item: copy, preview: SharePreview(copy.space.name)) {
                        Label("Share Copy…", systemImage: "square.and.arrow.up")
                    }
                    .id(include)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("workspace.copy.share")
                } else if copy != nil {
                    Text("Nothing to share").foregroundStyle(.secondary)
                }
            }
        }
        .padding(24)
        #if os(macOS)
        .frame(width: 400)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }
}
