import SwiftUI

public struct ImportSummary: View {
    public struct Row: Identifiable {
        public var id: String { title }
        public let title: String
        public let added, updated, existing, skipped: Int
        public let skipReasons: [String: Int]
        public var total: Int { added + updated + existing + skipped }

        public init(title: String, added: Int, updated: Int, existing: Int, skipped: Int,
                    skipReasons: [String: Int] = [:]) {
            self.title = title
            self.added = added
            self.updated = updated
            self.existing = existing
            self.skipped = skipped
            self.skipReasons = skipReasons
        }
    }
    let rows: [Row]
    let footer: String?
    var skipped: Int { rows.reduce(0) { $0 + $1.skipped } }

    public init(rows: [Row], footer: String? = nil) {
        self.rows = rows
        self.footer = footer
    }

    public static func reasons(_ counts: [String: Int]) -> some View {
        ForEach(counts.keys.sorted(), id: \.self) { reason in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(reason).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(counts[reason, default: 0].formatted())
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    public var body: some View {
        Section {
            Grid(alignment: .trailing, horizontalSpacing: 15, verticalSpacing: 9) {
                GridRow {
                    Text("Data").gridColumnAlignment(.leading)
                    Text("Imported")
                    Text("Updated")
                    Text("Already present")
                    Text("Skipped")
                }.font(.caption.weight(.medium)).foregroundStyle(.secondary)
                Divider()
                ForEach(rows) { row in
                    if row.total > 0 {
                        GridRow {
                            Text(row.title)
                            Text(row.added.formatted())
                            Text(row.updated.formatted())
                            Text(row.existing.formatted())
                            Text(row.skipped.formatted())
                        }
                    }
                }
            }
            .monospacedDigit()
            .frame(maxWidth: .infinity)
        } footer: {
            if let footer { Text(footer) }
        }
        if skipped > 0 {
            Section("Skipped · \(skipped.formatted())") {
                ForEach(rows) { row in
                    if row.skipped > 0 {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(row.title).fontWeight(.medium)
                            Self.reasons(row.skipReasons)
                        }
                    }
                }
            }
        }
    }
}
