/// The installed name stays short. About and support reports identify the publisher.
public struct VxAppName: Sendable, Equatable {
    public let short: String
    public var full: String { "Vezham \(short)" }
    public var aboutTitle: String { "About \(short)" }
    public var settingsTitle: String { "My \(short)" }

    public init(_ name: String) {
        let prefix = "Vezham "
        short = name.hasPrefix(prefix) ? String(name.dropFirst(prefix.count)) : name
    }
}
