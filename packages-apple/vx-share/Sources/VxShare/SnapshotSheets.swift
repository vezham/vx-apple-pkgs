import SwiftUI

public struct SnapshotLinkSheet<Preview: View>: View {
    private let objectID: UUID
    private let store: () throws -> CloudSnapshots
    private let data: () throws -> Data
    private let canPublish: Bool
    private let disclosure: String
    private let failureMessage: (Error) -> String
    private let preview: Preview
    @Environment(\.dismiss) private var dismiss
    @State private var reader: URL?
    @State private var missingKeyID: String?
    @State private var working = false
    @State private var loaded = false
    @State private var confirming = false
    @State private var message = ""

    public init(objectID: UUID, canPublish: Bool, disclosure: String, store: @escaping () throws -> CloudSnapshots,
                data: @escaping () throws -> Data, failureMessage: @escaping (Error) -> String,
                @ViewBuilder preview: () -> Preview) {
        self.objectID = objectID
        self.canPublish = canPublish
        self.disclosure = disclosure
        self.store = store
        self.data = data
        self.failureMessage = failureMessage
        self.preview = preview()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Share as Link", systemImage: "link").font(.headline)
                Spacer()
                if working { ProgressView().controlSize(.small) }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            preview
            Text(disclosure)
                .font(.callout).foregroundStyle(.secondary)
            if !message.isEmpty { Text(message).font(.callout) }
            if let reader {
                HStack {
                    ShareLink(item: reader) { Label("Share", systemImage: "square.and.arrow.up") }
                    Button("Copy Link") {
                        #if os(macOS)
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(reader.absoluteString, forType: .string)
                        #else
                        UIPasteboard.general.url = reader
                        #endif
                        message = "Link copied."
                    }
                    Spacer()
                    Button("Revoke", role: .destructive) { confirming = true }
                }
            }
            if loaded {
                Button(reader == nil ? "Create Link" : "Update Link") { Task { await perform(.publish) } }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canPublish)
            } else if !working {
                HStack {
                    Button("Try Again") { Task { await perform(.find) } }
                    if missingKeyID != nil {
                        Spacer()
                        Button("Revoke", role: .destructive) { confirming = true }
                    }
                }
            }
        }
        .padding(20)
        #if os(macOS)
        .frame(width: 460)
        #endif
        .disabled(working)
        .interactiveDismissDisabled(working)
        .task { await perform(.find) }
        .confirmationDialog("Revoke this link?", isPresented: $confirming) {
            Button("Revoke Link", role: .destructive) { Task { await perform(.revoke) } }
        } message: { Text("Saved copies will remain available to their recipients.") }
    }

    private enum Operation { case find, publish, revoke }
    private func perform(_ operation: Operation) async {
        guard !working else { return }
        working = true
        defer { working = false }
        message = ""
        do {
            let cloud = try store()
            switch operation {
            case .find: reader = try await cloud.find(objectID)
            case .publish:
                let bytes = try data()
                reader = try await cloud.publish(bytes, object: objectID, replacing: reader)
                message = "Link ready."
            case .revoke:
                if let reader {
                    try await cloud.revoke(objectID, expected: reader)
                } else if let missingKeyID {
                    try await cloud.revoke(objectID, expectedID: missingKeyID)
                } else { return }
                self.reader = nil
                message = "Link revoked."
            }
            missingKeyID = nil
            loaded = true
        } catch {
            if case ShareError.keyUnavailable(let id) = error { missingKeyID = id }
            else { missingKeyID = nil }
            reader = nil
            loaded = false
            message = failureMessage(error)
        }
    }
}

public struct SnapshotImportSheet<Archive, Preview: View>: View {
    @State private var link = ""
    @State private var archive: Archive?
    @State private var message = ""
    @State private var working = false
    @Environment(\.dismiss) private var dismiss
    private let close: (() -> Void)?
    private let accept: (Archive) -> Void

    private let prompt: String
    private let button: String
    private let fetch: @MainActor (String) async throws -> Archive
    private let failureMessage: (Error) -> String
    private let preview: (Archive) -> Preview

    public init(prompt: String, button: String, close: (() -> Void)? = nil,
                fetch: @escaping @MainActor (String) async throws -> Archive,
                failureMessage: @escaping (Error) -> String, accept: @escaping (Archive) -> Void,
                @ViewBuilder preview: @escaping (Archive) -> Preview) {
        self.prompt = prompt
        self.button = button
        self.fetch = fetch
        self.failureMessage = failureMessage
        self.preview = preview
        self.close = close
        self.accept = accept
    }

    private func finish() {
        if let close { close() } else { dismiss() }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Import Shared Link").font(.headline)
            SecureField(prompt, text: $link)
                .textFieldStyle(.roundedBorder)
                .onChange(of: link) { _, _ in archive = nil; message = "" }
            if let archive { preview(archive) }
            if !message.isEmpty { Text(message).font(.callout) }
            HStack {
                Button("Cancel") { finish() }.keyboardShortcut(.cancelAction)
                Spacer()
                if working { ProgressView().controlSize(.small) }
                if let archive {
                    Button(button) { finish(); accept(archive) }.buttonStyle(.borderedProminent)
                } else {
                    Button("Preview") {
                        let value = link.trimmingCharacters(in: .whitespacesAndNewlines)
                        working = true
                        Task {
                            defer { working = false }
                            do {
                                archive = try await fetch(value)
                                message = ""
                            } catch { message = failureMessage(error) }
                        }
                    }.disabled(link.isEmpty)
                }
            }
        }
        .padding(20)
        #if os(macOS)
        .frame(width: 460)
        #endif
        .disabled(working)
    }
}
