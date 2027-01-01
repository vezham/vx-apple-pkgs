#if os(macOS) && DEBUG
import Foundation

@MainActor
public final class LabMockServers {
    private var servers: [Int: LabHTTPServer] = [:]
    public init() {}
    public func start(_ port: Int, handler: @escaping LabHTTPServer.Handler) {
        guard servers[port] == nil, let number = UInt16(exactly: port), number > 0 else { return }
        let server = LabHTTPServer(port: number, handler: handler)
        server.start()
        servers[port] = server
    }
    public func stop(_ port: Int) { servers.removeValue(forKey: port)?.stop() }
    public func stopAll() {
        for server in servers.values { server.stop() }
        servers.removeAll()
    }
}

/// Only an explicit Lab bundle can clear its defaults. The host provides its
/// own mock storage cleanup, since its production data must never be inferred.
public struct LabProfile {
    public let identifier: String

    public init?(identifier: String, runningBundle: String? = Bundle.main.bundleIdentifier) {
        guard identifier.hasSuffix(".lab"), identifier == runningBundle else { return nil }
        self.identifier = identifier
    }

    @MainActor public func prepare(defaults: UserDefaults = .standard, resetKey: String,
                                   reset: Bool, clearFixtures: () -> Void) {
        guard reset || defaults.bool(forKey: resetKey) else { return }
        defaults.removePersistentDomain(forName: identifier)
        clearFixtures()
    }
}

public enum LabScenarios {
    @MainActor
    public static func run<Step, Result>(_ steps: [Step], delay: Double,
                                         perform: @MainActor (Step) async -> Result) async -> [Result] {
        var results: [Result] = []
        for step in steps {
            if delay.isFinite && delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            guard !Task.isCancelled else { break }
            results.append(await perform(step))
        }
        return results
    }
}
#endif
