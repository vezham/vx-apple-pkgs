# VxSync

Folder and private CloudKit sync with merge rules. Add the VxSync product from vx-apple-pkgs to the target that uses it.

Define a SyncSchema with a stable, distinct file namespace. Use a separate device UUID for each installation. The app provides the selected folder, per-scope key map, ordered collections and keys that track recreation. Run SyncFolderTransport.synchronize off the main thread and apply the returned state to the intended account and scope.

A missing key can mean a deletion. Pass the complete current map for that scope, including unchanged records. Test first sync, simultaneous changes, deletion and reopening with separate device IDs in a temporary folder.

For private CloudKit use PrivateSyncSchema to specify the container, record type, peer identity, erase namespace and inclusion rules. Keep account changes, opt-in, credentials, entitlements and any document-specific merge policy in the host. SyncMerge resolves keyed values. Editing a document concurrently may require finer-grained conflict resolution in the app.
