import Foundation
import Observation
import SwiftUI
import VxSync

/// A document library owned by the host app. The file, initial Spaces and sync
/// namespace are explicit so sample data and personal data can be isolated.
@MainActor @Observable
public final class WorkspaceStore<Value: WorkspaceContent, Schema: SyncSchema & Sendable> {
    public var workspace: WorkspaceLibrary<Value> {
        didSet {
            guard writable else { return }
            dirty = true
            pending?.cancel()
            pending = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                self?.flush()
            }
        }
    }
    public var value: Value {
        get { workspace.value }
        set { workspace.value = newValue }
    }
    public let sync: WorkspaceFolderSync<Schema>
    public private(set) var problem: String?
    public private(set) var writable = true
    private let file: URL
    @ObservationIgnored private var pending: Task<Void, Never>?
    @ObservationIgnored private var dirty = false

    public init(file: URL, initial: WorkspaceLibrary<Value>, syncScope: String, defaults: UserDefaults = .standard) {
        self.file = file
        sync = WorkspaceFolderSync(scope: syncScope, defaults: defaults)
        var initial = initial
        if FileManager.default.fileExists(atPath: file.path) {
            do {
                let data = try Data(contentsOf: file)
                if let saved = try? JSONDecoder().decode(WorkspaceLibrary<Value>.self, from: data) {
                    guard saved.isValid, saved.spaces.allSatisfy({ saved.data(for: $0.id)?.groups.isEmpty == false })
                    else { throw CocoaError(.fileReadCorruptFile) }
                    initial = saved
                } else {
                    let previous = try JSONDecoder().decode(Value.self, from: data)
                    guard !previous.groups.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
                    initial.value = previous
                    let backup = file.appendingPathExtension("before-spaces")
                    if !FileManager.default.fileExists(atPath: backup.path) {
                        try FileManager.default.copyItem(at: file, to: backup)
                    }
                }
            } catch {
                writable = false
                problem = "The library couldn’t be opened. The original file is untouched. " + error.localizedDescription
            }
        }
        workspace = initial
    }

    public func flush() {
        guard writable, dirty else { return }
        do {
            try save(workspace)
            dirty = false
            problem = nil
        } catch {
            problem = "Changes haven’t been saved. " + error.localizedDescription
        }
    }

    private func save(_ data: WorkspaceLibrary<Value>) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(data).write(to: file, options: .atomic)
    }

    public func moveSpace(_ id: UUID, to target: UUID) {
        let spaces = workspace.spaces
        guard let i = spaces.firstIndex(where: { $0.id == id }),
              let j = spaces.firstIndex(where: { $0.id == target }), i != j else { return }
        workspace.move(IndexSet(integer: i), to: i < j ? j + 1 : j)
    }

    public func synchronize() async {
        guard writable, sync.configured else { return }
        #if os(macOS)
        let device = Host.current().localizedName ?? "Mac"
        #else
        let device = UIDevice.current.model
        #endif
        await sync.synchronize(device: device) {
            self.flush()
            guard !self.dirty else { throw CocoaError(.fileWriteUnknown) }
            return try self.workspace.records()
        } apply: { records in
            var merged = self.workspace
            try merged.apply(records: records)
            try FileManager.default.createDirectory(at: self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(self.workspace).write(to: self.file.appendingPathExtension("before-sync"), options: .atomic)
            try self.save(merged)
            self.workspace = merged
            self.dirty = false
        }
    }
}

public extension View {
    func workspacePersistence<Value, Schema>(_ store: WorkspaceStore<Value, Schema>) -> some View {
        modifier(WorkspacePersistence(store: store))
    }
}

private struct WorkspacePersistence<Value: WorkspaceContent, Schema: SyncSchema & Sendable>: ViewModifier {
    @Environment(\.scenePhase) private var phase
    let store: WorkspaceStore<Value, Schema>

    func body(content: Content) -> some View {
        content
            .disabled(!store.writable)
            .safeAreaInset(edge: .bottom) {
                if let problem = store.problem {
                    HStack {
                        Label(problem, systemImage: "exclamationmark.triangle")
                        if store.writable { Button("Retry") { store.flush() } }
                    }.padding().background(.regularMaterial)
                }
            }
            .task(id: phase) {
                guard phase == .active else { return }
                while !Task.isCancelled {
                    await store.synchronize()
                    do { try await Task.sleep(for: .seconds(20)) } catch { return }
                }
            }
            .onChange(of: phase) { _, next in if next != .active { store.flush() } }
            .onDisappear { store.flush() }
            #if os(macOS)
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                store.flush()
            }
            #endif
    }
}
