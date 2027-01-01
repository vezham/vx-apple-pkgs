import Foundation
#if os(iOS)
import UIKit
#endif

/// Uses the host application's version, even when the view is bundled in a library.
public struct VxAppVersion: Sendable {
    public let version: String
    public let build: String?

    public init(bundle: Bundle = .main) {
        self.init(version: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
                  build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
    }

    init(version: String?, build: String?) {
        self.version = version.flatMap { $0.isEmpty ? nil : $0 } ?? "Unknown"
        self.build = build.flatMap { $0.isEmpty ? nil : $0 }
    }

    public var display: String { version + (build.map { " (\($0))" } ?? "") }

    @MainActor
    func report(appName: String, badge: String?, detail: String?) -> String {
        #if os(macOS)
        let system = "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
        #else
        let device = UIDevice.current
        let platform = device.userInterfaceIdiom == .pad ? "iPadOS" : device.systemName
        let system = "\(platform) \(device.systemVersion)"
        #endif
        #if arch(arm64)
        let architecture = "arm64"
        #elseif arch(x86_64)
        let architecture = "x86_64"
        #else
        let architecture = "Unknown"
        #endif
        var name = VxAppName(appName).full
        if let badge, !name.hasSuffix(" \(badge)") { name += " \(badge)" }
        return ["\(name) Version \(display)", detail, system, "Architecture: \(architecture)"]
            .compactMap { $0 }.joined(separator: "\n")
    }
}
