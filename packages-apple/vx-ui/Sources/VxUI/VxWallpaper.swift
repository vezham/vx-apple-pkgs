#if os(macOS)
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Renders a host-owned wallpaper. The caller owns preferences and the image location.
public struct VxWallpaper: View {
    private struct ReloadKey: Equatable {
        let theme: String
        let image: URL?
        let version: Int
    }

    public enum Style: String { case off, solid, gradient, image }
    let theme: Style
    let hue: Double
    let secondHue: Double
    let colorHex: String
    let solidColorHex: String
    let secondColorHex: String
    let intensity: Double
    let angle: Double
    let imageURL: URL?
    let imageVersion: Int

    public init(theme: Style, hue: Double = 0.58, secondHue: Double = 0.76, colorHex: String = "",
                solidColorHex: String = "", secondColorHex: String = "", intensity: Double = 1,
                angle: Double = 135, imageURL: URL? = nil, imageVersion: Int = 0) {
        self.theme = theme
        self.hue = hue
        self.secondHue = secondHue
        self.colorHex = colorHex
        self.solidColorHex = solidColorHex
        self.secondColorHex = secondColorHex
        self.intensity = intensity
        self.angle = angle
        self.imageURL = imageURL
        self.imageVersion = imageVersion
    }

    @Environment(\.colorScheme) private var colorScheme
    @State private var image: NSImage?

    private func color(_ hex: String, fallback hue: Double) -> Color {
        let base = WallpaperImage.color(hex: hex) ?? NSColor(calibratedHue: hue, saturation: 0.38, brightness: 0.92, alpha: 1)
        guard let rgb = base.usingColorSpace(.sRGB) else { return Color(nsColor: base) }
        let scale = colorScheme == .dark ? 0.42 : 1.0
        return Color(red: rgb.redComponent * scale, green: rgb.greenComponent * scale, blue: rgb.blueComponent * scale)
    }

    public var body: some View {
        ZStack {
            if theme == .solid { color(solidColorHex.isEmpty ? colorHex : solidColorHex, fallback: hue) }
            else if theme == .gradient {
                let radians = angle * .pi / 180
                let dx = cos(radians) / 2, dy = sin(radians) / 2
                LinearGradient(colors: [color(colorHex, fallback: hue), color(secondColorHex, fallback: secondHue)],
                               startPoint: UnitPoint(x: 0.5 - dx, y: 0.5 - dy), endPoint: UnitPoint(x: 0.5 + dx, y: 0.5 + dy))
            }
            else if theme == .image, let image { Image(nsImage: image).resizable().scaledToFill() }
        }
        .opacity(max(0, min(1, intensity)))
        .background(Color(nsColor: .textBackgroundColor))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .task(id: ReloadKey(theme: theme.rawValue, image: imageURL, version: imageVersion)) {
            image = theme == .image ? imageURL.flatMap { NSImage(contentsOf: $0) } : nil
        }
    }
}

public enum WallpaperPreset: String, CaseIterable, Identifiable {
    case dusk, sea, peach, mint, mono
    public var id: String { rawValue }
    public var colors: (String, String, Double) {
        switch self {
        case .dusk: ("E9B8A0", "8E86B8", 150)
        case .sea: ("BFE0DC", "5E8FA8", 160)
        case .peach: ("FBE0C8", "F0A58F", 135)
        case .mint: ("DDF0DC", "8FC7AA", 140)
        case .mono: ("F1EFEB", "B9B5AE", 90)
        }
    }
}

@MainActor public enum WallpaperImage {
    public static func color(hex: String) -> NSColor? {
        guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
        return NSColor(srgbRed: CGFloat((value >> 16) & 255) / 255, green: CGFloat((value >> 8) & 255) / 255,
                       blue: CGFloat(value & 255) / 255, alpha: 1)
    }

    public static func hex(_ color: Color) -> String? {
        func byte(_ value: CGFloat) -> Int { Int((min(1, max(0, value)) * 255).rounded()) }
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        return String(format: "%02X%02X%02X", byte(rgb.redComponent),
                      byte(rgb.greenComponent), byte(rgb.blueComponent))
    }

    public static func choose(copyingTo url: URL) -> Bool {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let source = panel.url else { return false }
        let accessed = source.startAccessingSecurityScopedResource()
        defer { if accessed { source.stopAccessingSecurityScopedResource() } }
        guard let values = try? source.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true, let size = values.fileSize, size > 0, size <= 15 * 1_024 * 1_024,
              let data = try? Data(contentsOf: source), NSImage(data: data) != nil else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return true
        } catch { return false }
    }
}
#endif
