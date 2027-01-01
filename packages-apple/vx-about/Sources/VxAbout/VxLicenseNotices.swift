import Foundation

public enum VxLicenseNotices {
    public typealias Notice = VxCreditsView.Notice

    public static func parse(_ markdown: String) -> [Notice] {
        ("\n" + markdown).components(separatedBy: "\n## ").dropFirst().compactMap { section in
            let parts = section.split(separator: "\n", maxSplits: 1)
            guard parts.count == 2 else { return nil }
            return Notice(title: String(parts[0]), text: parts[1].trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    public static func discover(in bundle: Bundle = .main, resource: String = "THIRD-PARTY-NOTICES",
                                names: [String: String] = [:]) -> [Notice] {
        var entries: [Notice] = []
        if let url = bundle.url(forResource: resource, withExtension: "md"),
           let markdown = try? String(contentsOf: url, encoding: .utf8) {
            entries += parse(markdown)
        }
        let packages = bundle.urls(forResourcesWithExtension: "bundle", subdirectory: nil) ?? []
        for bundle in [bundle] + packages.compactMap(Bundle.init(url:)) {
            for url in bundle.urls(forResourcesWithExtension: "txt", subdirectory: nil) ?? [] {
                let filename = url.lastPathComponent
                let suffix = "-LICENSE.txt"
                guard filename.hasSuffix(suffix), let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
                let key = String(filename.dropLast(suffix.count))
                entries.append(Notice(title: names[key] ?? key, text: text))
            }
        }
        return entries.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }
}
