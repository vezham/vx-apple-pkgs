import SwiftUI

public struct VxIconPicker: View {
    let current: String?
    let canReset: Bool
    let resetLabel: String
    let select: (String?) -> Void

    private let symbols: [String]
    @State private var showSymbols: Bool
    @State private var query = ""
    @FocusState private var searching: Bool

    public init(current: String?, resetLabel: String, canReset: Bool? = nil,
                symbols: [String]? = nil, select: @escaping (String?) -> Void) {
        self.canReset = canReset ?? (current != nil)
        self.current = current.map { VxIcon($0).pickerValue }
        self.resetLabel = resetLabel
        self.select = select
        self.symbols = symbols ?? Self.defaultSymbols
        _showSymbols = State(initialValue: self.current?.hasPrefix("symbol:") == true)
    }

    private static let defaultSymbols = ["star.fill", "bookmark.fill", "heart.fill", "flag.fill", "bolt.fill", "bell.fill", "lightbulb.fill", "square.grid.2x2.fill", "folder.fill", "calendar", "envelope.fill", "book.fill", "person.2.fill", "terminal.fill", "moon.fill", "sun.max.fill", "leaf.fill", "cloud.fill", "pawprint.fill", "gift.fill", "airplane", "music.note", "paintpalette.fill", "chevron.left.forwardslash.chevron.right"]
    @State private var category = 0
    private static let categories = [
        ("Smileys & Emotion", "face.smiling"), ("Animals & Nature", "sun.max"),
        ("Food & Drink", "cup.and.saucer"), ("Activities", "medal"),
        ("Travel & Places", "car"), ("Objects", "gift"),
        ("Symbols", "heart"), ("Flags", "flag")
    ]
    private static let emojiCatalog: [(group: String, glyph: String, name: String)] = {
        guard let url = Bundle.module.url(forResource: "emoji", withExtension: "tsv"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return data.split(separator: "\n").compactMap { line in
            let fields = line.split(separator: "\t")
            guard fields.count == 3 else { return nil }
            let group = fields[0] == "People & Body" ? "Smileys & Emotion" : String(fields[0])
            return (group, String(fields[1]), String(fields[2]))
        }
    }()

    private var term: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var choices: [(value: String, label: String)] {
        Self.matches(term: term, symbols: showSymbols ? symbols : nil, category: category)
    }

    static func matches(term: String, symbols: [String]?, category: Int) -> [(value: String, label: String)] {
        if let symbols {
            return symbols.compactMap { symbol in
                let label = symbol.replacingOccurrences(of: ".", with: " ").capitalized
                guard term.isEmpty || label.localizedCaseInsensitiveContains(term)
                    || symbol.localizedCaseInsensitiveContains(term) else { return nil }
                return ("symbol:" + symbol, label)
            }
        }
        if term.count == 1, term.unicodeScalars.contains(where: { $0.properties.isEmoji && !$0.isASCII }) {
            return [("emoji:" + term, Self.emojiCatalog.first(where: { $0.glyph == term })?.name ?? term)]
        }
        return Self.emojiCatalog.compactMap { item in
            guard term.isEmpty ? item.group == Self.categories[category].0 : item.name.localizedCaseInsensitiveContains(term) else { return nil }
            return ("emoji:" + item.glyph, item.name)
        }
    }

    public var body: some View {
        let results = choices
        VStack(spacing: 10) {
            Picker("Icon type", selection: $showSymbols) {
                Text("Emoji").tag(false)
                Text("Icon").tag(true)
            }.pickerStyle(.segmented)
            TextField(showSymbols ? "Search icons" : "Search or enter an emoji", text: $query)
                .textFieldStyle(.roundedBorder)
                .focused($searching)
                .onSubmit { if let first = results.first { select(first.value) } }
            ScrollView {
                if results.isEmpty {
                    Text("No matches").foregroundStyle(.secondary).padding()
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: showSymbols ? 8 : 0), count: showSymbols ? 6 : 8), spacing: 6) {
                        ForEach(results, id: \.value) { item in
                            Button { select(item.value) } label: {
                                Group {
                                    if showSymbols { VxIcon(item.value) }
                                    else { VxIcon(item.value).font(.system(size: 21)) }
                                }
                                .frame(width: 30, height: 30)
                                .background(current == item.value ? Color.accentColor.opacity(0.2) : .clear,
                                            in: .rect(cornerRadius: 6))
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .help(item.label)
                            .accessibilityLabel(item.label)
                        }
                    }
                }
            }
            .frame(height: 158)
            .id(showSymbols.description + query + String(category))
            if !showSymbols {
                HStack(spacing: 0) {
                    ForEach(Self.categories.indices, id: \.self) { index in
                        let (name, symbol) = Self.categories[index]
                        Button {
                            query = ""
                            category = index
                        } label: {
                            Image(systemName: symbol).frame(maxWidth: .infinity)
                                .foregroundStyle(category == index && term.isEmpty ? Color.accentColor : .secondary)
                        }
                        .buttonStyle(.plain)
                        .help(name)
                        .accessibilityLabel(name)
                        .accessibilityAddTraits(category == index && term.isEmpty ? .isSelected : [])
                    }
                }
            }
            if canReset { Button(resetLabel) { select(nil) } }
        }
        .padding(16).frame(width: 280)
        .onAppear { searching = true }
        .onChange(of: showSymbols) { searching = true }
    }
}
