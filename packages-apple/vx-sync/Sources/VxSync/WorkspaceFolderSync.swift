import Foundation
import Observation

/// One scope and installation per coordinator. Only a folder chosen by the user
/// is opened. The host supplies complete records, validation and durable storage.
@MainActor @Observable
public final class WorkspaceFolderSync<Schema: SyncSchema & Sendable> {
    public private(set) var status = "Off"
    public private(set) var busy = false
    public private(set) var lastSynced: Date?
    public private(set) var devices: [String] = []
    public var folderName: String? { folder?.lastPathComponent }
    public var configured: Bool { folder != nil }
    private var folder: URL?
    private let scope: String
    private let identity: UUID
    private let defaults: UserDefaults
    private let key: String

    public init(scope: String, defaults: UserDefaults = .standard) {
        self.scope = scope
        self.defaults = defaults
        let prefix = "\(Schema.namespace).\(scope).sync."
        key = prefix
        let id = defaults.string(forKey: prefix + "id").flatMap(UUID.init(uuidString:)) ?? UUID()
        identity = id
        defaults.set(id.uuidString, forKey: prefix + "id")
        guard let data = defaults.data(forKey: prefix + "bookmark") else { return }
        do {
            var stale = false
            #if os(macOS)
            let options: URL.BookmarkResolutionOptions = [.withSecurityScope, .withoutUI]
            #else
            let options: URL.BookmarkResolutionOptions = [.withoutUI]
            #endif
            let url = try URL(resolvingBookmarkData: data, options: options, relativeTo: nil,
                              bookmarkDataIsStale: &stale)
            if stale { try select(url) }
            folder = url
            lastSynced = defaults.object(forKey: prefix + "date") as? Date
            status = "Ready"
        } catch {
            status = "Choose the shared folder again."
        }
    }

    public func select(_ url: URL) throws {
        guard !busy else { throw CocoaError(.fileWriteUnknown) }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard url.isFileURL, try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        #if os(macOS)
        let options: URL.BookmarkCreationOptions = [.withSecurityScope]
        #else
        let options: URL.BookmarkCreationOptions = [.minimalBookmark]
        #endif
        let bookmark = try url.bookmarkData(options: options, includingResourceValuesForKeys: nil, relativeTo: nil)
        defaults.set(bookmark, forKey: key + "bookmark")
        defaults.removeObject(forKey: key + "date")
        folder = url
        lastSynced = nil
        devices = []
        status = "Ready"
    }

    public func disconnect() {
        guard !busy else { return }
        defaults.removeObject(forKey: key + "bookmark")
        defaults.removeObject(forKey: key + "date")
        folder = nil
        devices = []
        lastSynced = nil
        status = "Off"
    }

    public typealias Records = [String: String]

    public func synchronize(device: String, read: () throws -> Records,
                            apply: (Records) throws -> Void) async {
        guard let folder, !busy else { return }
        busy = true
        status = "Syncing…"
        defer { busy = false }
        do {
            let original = try read()
            let (changes, peers) = try await Task.detached(priority: .utility) { [identity, scope] in
                let access = folder.startAccessingSecurityScopedResource()
                defer { if access { folder.stopAccessingSecurityScopedResource() } }
                let records = try SyncFolderTransport<Schema>.synchronize(
                    in: folder, scope: scope, deviceID: identity, deviceName: device, current: original)
                let urls = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
                let prefix = "\(Schema.namespace)-sync-v1-\(scope)-"
                let names = urls.compactMap { url -> String? in
                    guard url.lastPathComponent.hasPrefix(prefix), url.pathExtension == "json",
                          let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
                          values.isRegularFile == true, values.isSymbolicLink != true,
                          let size = values.fileSize, size <= SyncFolderTransport<Schema>.maximumFileSize,
                          let data = try? SyncFolderTransport<Schema>.coordinatedRead(url),
                          let peer = SyncMerge<Schema>.decode(data, scope: scope),
                          let id = UUID(uuidString: peer.deviceID), id != identity,
                          url == SyncFolderTransport<Schema>.fileURL(in: folder, scope: scope, deviceID: id)
                    else { return nil }
                    return peer.deviceName ?? "Another device"
                }
                return (records, names.sorted())
            }.value
            // Carry through edits made while the file provider was responding.
            let latest = try read()
            var merged = changes
            for k in Set(original.keys).union(latest.keys) where latest[k] != original[k] {
                merged[k] = latest[k]
            }
            if merged != latest { try apply(merged) }
            devices = peers
            lastSynced = Date()
            defaults.set(lastSynced, forKey: key + "date")
            status = latest == original ? "Synced" : "Changes pending"
        } catch {
            status = "Sync failed. " + error.localizedDescription
        }
    }
}
