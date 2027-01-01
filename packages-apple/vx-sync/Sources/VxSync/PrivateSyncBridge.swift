import CloudKit
import CryptoKit
import Foundation

/// Exchanges timestamped folder entries through the current user's private CloudKit database.
public enum PrivateSyncBridge<Schema: PrivateSyncSchema> {
    public static var containerIdentifier: String? { Schema.containerIdentifier }

    private static var peer: UUID { Schema.peer }

    public static func account(in container: String) async throws -> String {
        try await CKContainer(identifier: container).userRecordID().recordName
    }

    public static func localFolder(beside configurationURL: URL, container: String, account: String, generation: String?) -> URL {
        let replica = container + "/" + account + (generation.map { "/" + $0 } ?? "")
        let key = SHA256.hash(data: Data(replica.utf8)).map { String(format: "%02x", $0) }.joined()
        return configurationURL.deletingLastPathComponent().appending(path: "CloudKit/" + key, directoryHint: .isDirectory)
    }

    /// Seed a new replica before the folder transport timestamps its first local values.
    public static func prepareNewReplica(folder: URL, deviceID: UUID, container: String, account: String, generation: String?) async throws {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let ownURL = SyncFolderTransport<Schema>.fileURL(in: folder, scope: Schema.scope, deviceID: deviceID)
        guard !FileManager.default.fileExists(atPath: ownURL.path) else { return }
        guard try await self.account(in: container) == account else { throw Schema.accountChanged }
        let db = CKContainer(identifier: container).privateCloudDatabase
        let records = try await fetchRecords(in: db)
        try validate(records, generation: generation)
        guard !records.isEmpty else { return }
        let entries = try SyncMerge<Schema>.merge(records.values.map(remoteEntries)).filter(cloudEligible)
        let peerURL = SyncFolderTransport<Schema>.fileURL(in: folder, scope: Schema.scope, deviceID: peer)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try SyncFolderTransport<Schema>.coordinatedWrite(try encoded(entries), to: peerURL)
    }

    private static func remoteEntries(_ record: CKRecord) throws -> [String: SyncEntry] {
        if record["snapshot"] == nil, record["eraseGeneration"] as? String != nil { return [:] }
        guard let asset = record["snapshot"] as? CKAsset, let url = asset.fileURL else {
            throw SyncFolderTransport<Schema>.TransportError.invalidDeviceFile
        }
        return try decode(Data(contentsOf: url, options: .mappedIfSafe), owner: peer)
    }

    private static func cloudEligible(_ entry: (key: String, value: SyncEntry)) -> Bool {
        Schema.includes(entry.key)
    }

    private static func encoded(_ entries: [String: SyncEntry]) throws -> Data {
        let file = SyncFile(deviceID: peer.uuidString.lowercased(), deviceName: "iCloud",
                                   scope: Schema.scope, writtenAt: Date().timeIntervalSince1970, entries: entries)
        guard let data = SyncMerge<Schema>.encode(file), data.count <= SyncFolderTransport<Schema>.maximumFileSize else {
            throw SyncFolderTransport<Schema>.TransportError.deviceFileTooLarge
        }
        return data
    }

    public static func exchange(folder: URL, deviceID: UUID, container: String, account: String, generation: String?) async throws {
        guard try await self.account(in: container) == account else {
            throw Schema.accountChanged
        }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let ownURL = SyncFolderTransport<Schema>.fileURL(in: folder, scope: Schema.scope, deviceID: deviceID)
        let local = try decode(SyncFolderTransport<Schema>.coordinatedRead(ownURL), owner: deviceID)
        let database = CKContainer(identifier: container).privateCloudDatabase
        var records = try await fetchRecords(in: database)
        try validate(records, generation: generation)
        // The original snapshot remains readable, including changes from a 1.0.6 peer.
        var candidates = local
        if let legacy = records.removeValue(forKey: legacyID) {
            candidates = try SyncMerge<Schema>.merge([local, remoteEntries(legacy)])
        }
        let buckets = Dictionary(grouping: candidates.filter(cloudEligible), by: { shardID(for: $0.key) })
        var combined: [String: SyncEntry] = [:]
        for id in shardIDs where buckets[id] != nil || records[id] != nil {
            let localPart = Dictionary(uniqueKeysWithValues: (buckets[id] ?? []).map { ($0.key, $0.value) })
            do {
                let merged = try await saveShard(id, record: records[id], local: localPart, database: database, generation: generation)
                combined.merge(merged) { old, new in SyncMerge<Schema>.wins(new, over: old) ? new : old }
            } catch let error as Schema.Failure { throw error }
            catch { throw RecordFailure(id: id, reason: error.localizedDescription) }
        }
        let peerURL = SyncFolderTransport<Schema>.fileURL(in: folder, scope: Schema.scope, deviceID: peer)
        try SyncFolderTransport<Schema>.coordinatedWrite(try encoded(combined), to: peerURL)
    }

    private static var legacyID: CKRecord.ID { CKRecord.ID(recordName: Schema.namespace + "-v1") }
    private static var shardIDs: [CKRecord.ID] {
        (0..<16).map { CKRecord.ID(recordName: Schema.namespace + "-v2-" + String($0, radix: 16)) }
    }

    // After erasure all 17 fixed records retain only a generation marker. A stale writer
    // must match both the generation and CloudKit change tag before publishing again.
    public static func validate(_ records: [CKRecord.ID: CKRecord], generation: String?) throws {
        for id in [legacyID] + shardIDs {
            guard (records[id]?["eraseGeneration"] as? String) == generation else {
                throw Schema.erased
            }
        }
    }

    public static func connectionState(container: String, account: String) async throws -> (generation: String?, pendingErase: String?) {
        guard try await self.account(in: container) == account else { throw Schema.accountChanged }
        let db = CKContainer(identifier: container).privateCloudDatabase
        let records = try await fetchRecords(in: db, desiredKeys: ["eraseGeneration"])
        return try connectionState(records)
    }

    public static func connectionState(_ records: [CKRecord.ID: CKRecord]) throws -> (generation: String?, pendingErase: String?) {
        let generations = Set(([legacyID] + shardIDs).map { records[$0]?["eraseGeneration"] as? String })
        if generations.count == 1 { return (records[legacyID]?["eraseGeneration"] as? String, nil) }
        if generations.count == 2 {
            for previous in generations {
                let next = nextGeneration(after: previous)
                if generations.contains(next) { return (previous, next) }
            }
        }
        throw Schema.erased
    }

    // Two devices confirming the same erase must converge even when each saves only some shards.
    public static func nextGeneration(after generation: String?) -> String {
        SHA256.hash(data: Data((Schema.eraseNamespace + (generation ?? "")).utf8))
            .map { String(format: "%02x", $0) }.joined()
    }

    public static func eraseChanges(_ records: [CKRecord.ID: CKRecord], from generation: String?,
                             to newGeneration: String) throws -> [CKRecord] {
        var changes: [CKRecord] = []
        for id in [legacyID] + shardIDs {
            let record = records[id] ?? CKRecord(recordType: Schema.recordType, recordID: id)
            let marker = record["eraseGeneration"] as? String
            if marker == newGeneration { continue }
            guard marker == generation else { throw Schema.erased }
            record["snapshot"] = nil
            record["eraseGeneration"] = newGeneration
            changes.append(record)
        }
        return changes
    }

    public static func erase(container: String, account: String, from generation: String?, to newGeneration: String) async throws {
        let db = CKContainer(identifier: container).privateCloudDatabase
        for _ in 0..<3 {
            guard try await self.account(in: container) == account else { throw Schema.accountChanged }
            let records = try await fetchRecords(in: db, desiredKeys: ["eraseGeneration", "snapshot"])
            let changes = try eraseChanges(records, from: generation, to: newGeneration)
            if changes.isEmpty { return }
            let result = try await db.modifyRecords(saving: changes, deleting: [], savePolicy: .ifServerRecordUnchanged,
                                                    atomically: false)
            var conflicted = false
            for record in changes {
                guard let saved = result.saveResults[record.recordID] else { throw URLError(.badServerResponse) }
                do { _ = try saved.get() }
                catch let error as CKError where error.code == .serverRecordChanged { conflicted = true }
            }
            if !conflicted { return }
        }
        throw URLError(.cannotWriteToFile)
    }

    private static func shardID(for key: String) -> CKRecord.ID {
        let bucket = SHA256.hash(data: Data(key.utf8)).withUnsafeBytes { Int($0[0] >> 4) }
        return shardIDs[bucket]
    }

    private struct RecordFailure: LocalizedError {
        let id: CKRecord.ID
        let reason: String
        var errorDescription: String? { "iCloud record " + id.recordName + ": " + reason }
    }

    private static func fetchRecords(in db: CKDatabase, desiredKeys: [String]? = nil) async throws -> [CKRecord.ID: CKRecord] {
        let results = try await db.records(for: [legacyID] + shardIDs, desiredKeys: desiredKeys)
        var found: [CKRecord.ID: CKRecord] = [:]
        for id in [legacyID] + shardIDs {
            guard let result = results[id] else { throw RecordFailure(id: id, reason: "Missing server response") }
            do { found[id] = try result.get() }
            catch let error as CKError where error.code == .unknownItem { continue }
            catch { throw RecordFailure(id: id, reason: error.localizedDescription) }
        }
        return found
    }

    private static func saveShard(_ id: CKRecord.ID, record initial: CKRecord?, local: [String: SyncEntry],
                                  database: CKDatabase, generation: String?) async throws -> [String: SyncEntry] {
        var record = initial ?? CKRecord(recordType: Schema.recordType, recordID: id)
        for attempt in 0..<3 {
            guard (record["eraseGeneration"] as? String) == generation else { throw Schema.erased }
            let remote = record.recordChangeTag == nil ? [:] : try remoteEntries(record)
            let merged = SyncMerge<Schema>.merge([local, remote]).filter(cloudEligible)
            if merged == remote { return merged }
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try encoded(merged).write(to: file, options: .atomic)
            defer { try? FileManager.default.removeItem(at: file) }
            record["snapshot"] = CKAsset(fileURL: file)
            do {
                let saved = try await database.modifyRecords(saving: [record], deleting: [],
                                                             savePolicy: .ifServerRecordUnchanged)
                guard let result = saved.saveResults[id] else { throw URLError(.badServerResponse) }
                _ = try result.get()
                return merged
            } catch let error as CKError where error.code == .serverRecordChanged && attempt < 2 {
                record = try await database.record(for: id)
            }
        }
        throw URLError(.cannotWriteToFile)
    }

    private static func decode(_ data: Data, owner: UUID) throws -> [String: SyncEntry] {
        guard data.count <= SyncFolderTransport<Schema>.maximumFileSize,
              let file = SyncMerge<Schema>.decode(data, scope: Schema.scope), UUID(uuidString: file.deviceID) == owner else {
            throw SyncFolderTransport<Schema>.TransportError.invalidDeviceFile
        }
        return file.entries
    }
}
