import SwiftUI

public struct CanvasCard: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable { case page, note, image, drawing }
    public let id: UUID
    public var kind: Kind
    public var x: Double
    public var y: Double
    public var title: String
    public var text: String
    public var url: URL?
    public var imageName: String?
    public var strokes: [[CanvasPoint]]?
    public var width: Double?
    public var height: Double?
    public var noteColor: String?

    public enum NoteColor: String, CaseIterable, Identifiable {
        case yellow, pink, blue, green
        public var id: String { rawValue }
        public var label: String { rawValue.capitalized }
        public var tint: Color {
            switch self { case .yellow: .yellow; case .pink: .pink; case .blue: .blue; case .green: .green }
        }
        public var html: String {
            switch self { case .yellow: "#fff8cc"; case .pink: "#ffe3ee"; case .blue: "#e1edff"; case .green: "#e4f5e2" }
        }
    }
    public var resolvedNoteColor: NoteColor { noteColor.flatMap(NoteColor.init(rawValue:)) ?? .yellow }

    public var cardWidth: Double {
        let standard = kind == .image || kind == .drawing ? 320.0 : 260.0
        guard let width, width.isFinite else { return standard }
        return min(1000, max(180, width))
    }
    public var cardHeight: Double {
        let standard = kind == .image || kind == .drawing ? 230.0 : 190.0
        guard let height, height.isFinite else { return standard }
        return min(800, max(140, height))
    }

    public init(id: UUID = UUID(), kind: Kind, x: Double, y: Double, title: String, text: String = "", url: URL? = nil,
         imageName: String? = nil, strokes: [[CanvasPoint]]? = nil) {
        self.id = id; self.kind = kind; self.x = x; self.y = y
        self.title = title; self.text = text; self.url = url; self.imageName = imageName; self.strokes = strokes
    }
}

public struct CanvasPoint: Codable, Equatable, Sendable {
    public init(x: Double, y: Double) { self.x = x; self.y = y }
    public var x: Double
    public var y: Double
}

public struct CanvasBoard: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var name: String
    public var cards: [CanvasCard]
    public init(id: UUID = UUID(), name: String, cards: [CanvasCard] = []) {
        self.id = id; self.name = name; self.cards = cards
    }
}


public extension CanvasCard {
    mutating func move(by delta: CGSize, in area: CGSize = .init(width: 2400, height: 1800)) {
        guard delta.width.isFinite, delta.height.isFinite else { return }
        x = min(area.width - cardWidth / 2, max(cardWidth / 2, x + delta.width))
        y = min(area.height - cardHeight / 2, max(cardHeight / 2, y + delta.height))
    }

    mutating func resize(by delta: CGSize, in area: CGSize = .init(width: 2400, height: 1800)) {
        guard delta.width.isFinite, delta.height.isFinite else { return }
        width = min(1000, max(180, cardWidth + delta.width))
        height = min(800, max(140, cardHeight + delta.height))
        move(by: .zero, in: area)
    }
}
