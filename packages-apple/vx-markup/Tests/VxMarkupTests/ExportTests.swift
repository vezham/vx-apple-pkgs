#if os(macOS)
import XCTest
import VxMarkup
import CoreGraphics

final class ExportTests: XCTestCase {
    func testRasterAndPDF() throws {
        let canvas = try XCTUnwrap(CGContext(data: nil, width: 90, height: 60, bitsPerComponent: 8,
                                            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let image = try XCTUnwrap(canvas.makeImage())
        let arrow = Annotation(shape: .arrow(from: .zero, to: CGPoint(x: 48, y: 32)), lineWidth: 2)
        let png = try XCTUnwrap(AnnotationRenderer.pngData(image, annotations: [arrow], scale: 2))
        let pdf = try XCTUnwrap(AnnotationRenderer.pdfData(image, annotations: [arrow], scale: 2))
        XCTAssertEqual(Array(png.prefix(4)), [0x89, 0x50, 0x4E, 0x47])
        XCTAssertTrue(pdf.starts(with: Data("%PDF".utf8)))
    }
}
#endif
