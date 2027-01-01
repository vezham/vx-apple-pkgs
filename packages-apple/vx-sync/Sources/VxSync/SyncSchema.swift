import Foundation

/// Use a unique, stable file namespace per app. Only the host interprets keys.
public protocol SyncSchema {
    static var namespace: String { get }
    static func isOrderedCollection(_ key: String) -> Bool
    static func tracksRecreation(_ key: String) -> Bool
}

public extension SyncSchema {
    static func isOrderedCollection(_ key: String) -> Bool { false }
    static func tracksRecreation(_ key: String) -> Bool { false }
}

public protocol PrivateSyncSchema: SyncSchema {
    associatedtype Failure: Error
    static var accountChanged: Failure { get }
    static var erased: Failure { get }
    static var containerIdentifier: String? { get }
    static var scope: String { get }
    static var recordType: String { get }
    static var eraseNamespace: String { get }
    static var peer: UUID { get }
    static func includes(_ key: String) -> Bool
}
