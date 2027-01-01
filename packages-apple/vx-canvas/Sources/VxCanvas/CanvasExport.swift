#if os(macOS)
import SwiftUI
import AppKit

/// Static, interaction-free rendering used for a lossless single-board PNG export.
public struct CanvasExportCanvas: View {
    let board: CanvasBoard
    let imageURL: (String?) -> URL?
    public init(board: CanvasBoard, imageURL: @escaping (String?) -> URL?) {
        self.board = board
        self.imageURL = imageURL
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            Color(nsColor: .underPageBackgroundColor)
            CanvasGrid()
            ForEach(board.cards) { card in
                CanvasExportCard(card: card, imageURL: imageURL(card.imageName))
                    .position(x: card.x, y: card.y)
            }
        }
        .frame(width: 2400, height: 1800)
        .clipped()
    }
}

private struct CanvasExportCard: View {
    let card: CanvasCard
    let imageURL: URL?

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(card.title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
            switch card.kind {
            case .page:
                Text(card.url?.absoluteString ?? "").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
            case .note:
                Text(card.text).font(.system(size: 13)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            case .image:
                if let imageURL, let image = NSImage(contentsOf: imageURL) {
                    Image(nsImage: image).resizable().scaledToFit()
                        .overlay { CanvasImageStrokes(strokes: card.strokes ?? []).allowsHitTesting(false) }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            case .drawing:
                CanvasDoodle(strokes: card.strokes ?? [])
            }
        }
        .padding(12)
        .frame(width: card.cardWidth, height: card.cardHeight)
        .background(card.kind == .note ? card.resolvedNoteColor.tint.opacity(0.2) : Color(nsColor: .textBackgroundColor),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.1)))
    }
}

public struct CanvasDoodle: View {
    let strokes: [[CanvasPoint]]
    public init(strokes: [[CanvasPoint]]) { self.strokes = strokes }

    public var body: some View {
        Canvas { context, _ in
            for stroke in strokes {
                guard let first = stroke.first else { continue }
                if stroke.count == 1 {
                    let dot = CGRect(x: first.x - 1.5, y: first.y - 1.5, width: 3, height: 3)
                    context.fill(Path(ellipseIn: dot), with: .color(.primary))
                    continue
                }
                var path = Path()
                path.move(to: CGPoint(x: first.x, y: first.y))
                for point in stroke.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: point.y)) }
                context.stroke(path, with: .color(.primary), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

public struct CanvasGrid: View {
    public init() {}
    public var body: some View {
        Canvas { context, size in
            var path = Path()
            for x in stride(from: 0.0, through: size.width, by: 28) {
                for y in stride(from: 0.0, through: size.height, by: 28) {
                    path.addEllipse(in: CGRect(x: x, y: y, width: 1.3, height: 1.3))
                }
            }
            context.fill(path, with: .color(.primary.opacity(0.09)))
        }.allowsHitTesting(false)
    }
}

/// Image annotation coordinates are normalized so they follow the card in exports.
public struct CanvasImageStrokes: View {
    let strokes: [[CanvasPoint]]
    public init(strokes: [[CanvasPoint]]) { self.strokes = strokes }
    public var body: some View {
        Canvas { context, size in
            for stroke in strokes {
                guard let first = stroke.first else { continue }
                var path = Path()
                path.move(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
                if stroke.count == 1 { path.addLine(to: CGPoint(x: first.x * size.width, y: first.y * size.height)) }
                for point in stroke.dropFirst() { path.addLine(to: CGPoint(x: point.x * size.width, y: point.y * size.height)) }
                context.stroke(path, with: .color(.red), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
        }
    }
}
#endif
