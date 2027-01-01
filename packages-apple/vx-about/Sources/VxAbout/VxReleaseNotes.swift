import SwiftUI

/// A level-two Markdown heading starts each release. Keep the order of the source file.
public struct VxReleaseHistory: Sendable {
    public static let defaultTitle = "What’s New"

    public struct Release: Sendable, Equatable {
        public let title: String
        public let body: String
    }

    public let releases: [Release]

    /// Record a first launch silently and present a changed version at most once.
    public static func shouldPresentAfterUpdate(prefix: String = "releaseNotes",
                                                defaults: UserDefaults = .standard,
                                                version: String? = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) -> Bool {
        guard let version, !version.isEmpty else { return false }
        let key = prefix + ".lastSeenVersion"
        let previous = defaults.string(forKey: key)
        guard previous != version else { return false }
        defaults.set(version, forKey: key)
        let enabled = defaults.object(forKey: prefix + ".showAfterUpdates") as? Bool ?? true
        return previous != nil && enabled
    }

    public init(bundle: Bundle = .main, resource: String = "whats-new") {
        let text = bundle.url(forResource: resource, withExtension: "md")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        self.init(markdown: text ?? "")
    }

    public init(markdown: String) {
        let text = "\n" + markdown.replacingOccurrences(of: "\r\n", with: "\n")
        releases = text.components(separatedBy: "\n## ").dropFirst().compactMap { section in
            guard let newline = section.firstIndex(of: "\n") else { return nil }
            let title = section[..<newline].trimmingCharacters(in: .whitespaces)
            let body = section[newline...].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, !body.isEmpty else { return nil }
            return Release(title: title, body: body)
        }
    }
}

private struct ReleaseList: View {
    let releases: ArraySlice<VxReleaseHistory.Release>

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                if releases.isEmpty { Text("Release notes are unavailable in this build.") }
                ForEach(releases.indices, id: \.self) { index in
                    let release = releases[index]
                    VStack(alignment: .leading, spacing: 5) {
                        Text(release.title).font(.headline).accessibilityAddTraits(.isHeader)
                        Text(.init(release.body))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
    }
}

#if os(macOS)
public struct VxReleaseNotes: View {
    @Environment(\.dismiss) private var dismiss
    private let title: String
    private let history: VxReleaseHistory
    private let limit: Int
    private let viewAll: () -> Void

    public init(title: String = VxReleaseHistory.defaultTitle, history: VxReleaseHistory, limit: Int = 5, viewAll: @escaping () -> Void) {
        self.title = title
        self.history = history
        self.limit = max(0, limit)
        self.viewAll = viewAll
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            ReleaseList(releases: history.releases.prefix(limit))
            Divider()
            Button("View all releases") {
                dismiss()
                viewAll()
            }
        }
        .padding(20)
        .frame(minWidth: 550, minHeight: 450)
    }
}
#endif

public struct VxReleaseHistoryPage: View {
    private let title: String
    private let history: VxReleaseHistory

    public init(title: String = VxReleaseHistory.defaultTitle, history: VxReleaseHistory) {
        self.title = title
        self.history = history
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            ReleaseList(releases: history.releases[...])
        }
        .padding(24)
        .frame(maxWidth: 800)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
