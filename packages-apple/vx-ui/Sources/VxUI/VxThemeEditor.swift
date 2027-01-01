#if os(macOS)
import SwiftUI
import AppKit

public enum VxThemeColor {
    public static func hsl(_ hue: Double, _ saturation: Double, _ lightness: Double) -> NSColor {
        let s = max(0, min(1, saturation)), l = max(0, min(1, lightness))
        let a = s * min(l, 1 - l)
        func f(_ n: Double) -> Double {
            let k = (n + hue / 30).truncatingRemainder(dividingBy: 12)
            return l - a * max(-1, min(k - 3, 9 - k, 1))
        }
        return NSColor(srgbRed: f(0), green: f(8), blue: f(4), alpha: 1)
    }

    public static func luminance(_ c: NSColor) -> Double {
        guard let c = c.usingColorSpace(.sRGB) else { return 0.5 }
        return 0.2126 * c.redComponent + 0.7152 * c.greenComponent + 0.0722 * c.blueComponent
    }

}

public struct VxThemeEditor: View {
    @Binding var themeHue: Double?
    @Binding var themeShade: Double?
    @Binding var appearance: String?
    @Binding var gradient: VxGradient?
    let presets: [(name: String, hue: Double)]
    let resolvedHue: Double
    let defaultShade: Double
    let saturation: Double
    let appearanceHint: String

    public init(hue: Binding<Double?>, shade: Binding<Double?>, appearance: Binding<String?>,
                gradient: Binding<VxGradient?>, presets: [(name: String, hue: Double)],
                resolvedHue: Double, defaultShade: Double = 0.3, saturation: Double = 0.55,
                appearanceHint: String = "Auto follows the app appearance.",
                save: @escaping () -> Void = {}) {
        _themeHue = hue
        _themeShade = shade
        _appearance = appearance
        _gradient = gradient
        self.presets = presets
        self.resolvedHue = resolvedHue
        self.defaultShade = defaultShade
        self.saturation = saturation
        self.appearanceHint = appearanceHint
        self.save = save
    }

    let save: () -> Void

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                label("Colour")
                // Spread across the strip's width, so each sits roughly over its own colour below.
                HStack(spacing: 0) {
                    ForEach(presets, id: \.name) { preset in
                        let selected = gradient == nil && (themeHue.map { abs($0 - preset.hue) < 1 } ?? false)
                        Button {
                            withAnimation(VxMotion.system().snappy) { gradient = nil; themeHue = preset.hue }
                            save()
                        } label: {
                            Circle()
                                .fill(Color(nsColor: VxThemeColor.hsl(preset.hue, saturation, 0.55)))
                                .frame(width: 18, height: 18)
                                .overlay(Circle().strokeBorder(.primary.opacity(selected ? 0.6 : 0), lineWidth: 2).padding(-3))
                                .contentShape(.circle)
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity)
                        .help(preset.name)
                        .accessibilityLabel(preset.name)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                HueStrip(saturation: saturation, hue: Binding(
                    get: { themeHue ?? resolvedHue },
                    set: { gradient = nil; themeHue = $0 }), save: save)
            }

            VxGradientEditor(gradient: $gradient, save: save)
            VStack(alignment: .leading, spacing: 6) {
                label("Shade")
                Slider(value: Binding(
                    get: { themeShade ?? defaultShade },
                    set: { gradient = nil; themeShade = abs($0 - defaultShade) < 0.01 ? nil : $0; save() }),
                       in: 0...1) {
                    Text("Shade")
                } minimumValueLabel: {
                    Text("Lighter")
                } maximumValueLabel: {
                    Text("Darker")
                }
                .labelsHidden()
                .controlSize(.small)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                label("Appearance")
                VxAppearanceTabs(value: Binding(
                    get: { appearance ?? "" },
                    set: { appearance = $0.isEmpty ? nil : $0; save() }))
                Text(appearanceHint)
                    .font(.caption).foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Revert to Original") {
                    withAnimation(VxMotion.system().snappy) {
                        gradient = nil
                        themeHue = nil
                        themeShade = nil
                        appearance = nil
                    }
                    save()
                }
                .help("Restore the original colour and appearance")
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .disabled(gradient == nil && themeHue == nil && themeShade == nil && appearance == nil)
            }
        }
        .padding(16)
        .frame(width: 290)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
    }
}

/// Every hue along a soft strip; drag or click to pick one.
private struct HueStrip: View {
    let saturation: Double
    @Binding var hue: Double
    let save: () -> Void

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(colors: stride(from: 0.0, through: 360, by: 30).map {
                        Color(nsColor: VxThemeColor.hsl($0, saturation, 0.6))
                    }, startPoint: .leading, endPoint: .trailing))
                    .overlay(Capsule().strokeBorder(.primary.opacity(0.1)))
                Circle()
                    .fill(Color(nsColor: VxThemeColor.hsl(hue, saturation, 0.55)))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    .frame(width: 18, height: 18)
                    .offset(x: (hue / 360) * (width - 18))
                    .allowsHitTesting(false)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                hue = max(0, min(1, (g.location.x - 9) / max(1, width - 18))) * 360
            }.onEnded { _ in save() })
        }
        .frame(height: 18)
        .accessibilityElement()
        .accessibilityLabel("Colour")
        .accessibilityValue("Hue \(Int(hue)) degrees")
        .accessibilityAdjustableAction { direction in
            hue = max(0, min(360, hue + (direction == .increment ? 10 : -10)))
            save()
        }
    }
}

enum AppearanceChoice: String, CaseIterable {
    case auto = "", light, dark
    var title: String { switch self { case .auto: "Auto"; case .light: "Light"; case .dark: "Dark" } }
    var symbol: String { switch self { case .auto: "circle.lefthalf.filled"; case .light: "sun.max"; case .dark: "moon" } }
}

/// The Liquid Glass switch (the same one as SilicaOS) for Auto, Light and Dark, over the stored string.
public struct VxAppearanceTabs: View {
    @Binding var value: String

    public init(value: Binding<String>) { _value = value }

    public var body: some View {
        GlassTabs(selection: Binding(get: { AppearanceChoice(rawValue: value) ?? .auto }, set: { value = $0.rawValue }),
                  options: AppearanceChoice.allCases, title: \.title, symbol: \.symbol)
    }
}
#endif
