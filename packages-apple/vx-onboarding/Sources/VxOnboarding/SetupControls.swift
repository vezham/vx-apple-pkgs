#if os(macOS)
import SwiftUI
import AppKit

public extension Color {
    static func hex(_ v: Int) -> Self {
        Color(
            red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255,
            blue: Double(v & 255) / 255)
    }
    static let jade = Color.hex(0x04866e)
}
public struct SetupTintTile: View {
    var symbol: String
    var color: Color
    var size: CGFloat
    public init(_ s: String, _ c: Color, _ size: CGFloat = 36) {
        symbol = s
        color = c
        self.size = size
    }
    public var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.48, weight: .semibold)).foregroundStyle(
            .white
        )
        .frame(width: size, height: size)
        .background(color.gradient, in: .rect(cornerRadius: size * 0.25))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.25).strokeBorder(.white.opacity(0.35), lineWidth: 0.8)
        )
        .shadow(color: color.opacity(0.2), radius: size * 0.13, y: size * 0.07)
    }
}
public struct SetupPaper: ViewModifier {
    @Environment(\.colorScheme) var scheme
    var radius: CGFloat
    var interactive: Bool
    public init(radius: CGFloat, interactive: Bool) { self.radius = radius; self.interactive = interactive }
    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let dark = scheme == .dark
        let glass: Glass = interactive ? .regular.interactive() : .regular
        content
            .background {
                shape.fill(dark ? Color.hex(0x1d2731).opacity(0.86) : .white.opacity(0.79)).glassEffect(
                    glass, in: shape)
            }
            .overlay(
                shape.strokeBorder(Color.white.opacity(dark ? 0.135 : 0.82), lineWidth: 1).allowsHitTesting(
                    false)
            )
            .shadow(color: Color.hex(0x06192d).opacity(dark ? 0.25 : 0.085), radius: 18, y: 7)
    }
}
private struct SetupButtonPointer: ViewModifier {
    @Environment(\.isEnabled) private var enabled
    @State private var hovering = false
    @State private var pushed = false

    public func body(content: Content) -> some View {
        // Keep tracking the pointer while disabled, but preserve the button's real enabled state.
        content
            .environment(\.isEnabled, enabled)
            .onHover { hovering = $0 }
            .environment(\.isEnabled, true)
            .onChange(of: enabled && hovering) { _, active in setHand(active) }
            .onDisappear {
                hovering = false
                setHand(false)
            }
    }

    // Panels can replace a hovered button without sending a mouse exit.
    private func setHand(_ active: Bool) {
        guard active != pushed else { return }
        pushed = active
        if active { NSCursor.pointingHand.push() } else { NSCursor.pop() }
    }
}
public extension View {
    func setupButtonPointer() -> some View {
        modifier(SetupButtonPointer())
    }
    func paper(_ radius: CGFloat = 24, active: Bool = false) -> some View {
        modifier(SetupPaper(radius: radius, interactive: active))
    }
    func soft(_ radius: CGFloat = 14) -> some View {
        background(Color.primary.opacity(0.053), in: .rect(cornerRadius: radius))
    }
    func noteStyle() -> some View {
        font(.system(size: 13.5)).foregroundStyle(.secondary).fixedSize(
            horizontal: false, vertical: true)
    }
}
public struct SetupAction: View {
    var label: String, glyph: String
    var primary: Bool
    var action: () -> Void
    public init(_ s: String, _ symbol: String = "", primary: Bool = true, _ action: @escaping () -> Void) {
        label = s
        glyph = symbol
        self.primary = primary
        self.action = action
    }
    public var body: some View {
        let item = Button(action: action) {
            HStack(spacing: 8) {
                Text(label).lineLimit(1)
                if !glyph.isEmpty { Image(systemName: glyph).imageScale(.small) }
            }
            .font(.system(size: 14, weight: .semibold)).padding(.horizontal, 18).frame(minHeight: 40)
            .foregroundStyle(primary ? Color.white : Color.primary).contentShape(.capsule)
        }.controlSize(.large).buttonBorderShape(.capsule)
        item.buttonStyle(.plain).setupButtonPointer().background {
            Capsule().fill(primary ? Color.jade : Color.primary.opacity(0.075)).glassEffect(
                primary ? .regular.tint(Color.jade).interactive() : .regular.interactive(), in: .capsule)
        }
    }
}
public struct SetupWave: Shape {
    let n: Int
    public init(n: Int) { self.n = n }
    public func path(in r: CGRect) -> Path {
        let w = r.width
        let h = r.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * w, y: y * h) }
        var path = Path()
        if n == 0 {
            path.move(to: p(-0.01, 0.33))
            path.addCurve(to: p(1.05, 0.93), control1: p(0.23, 0.94), control2: p(0.5, 0.97))
        } else if n == 1 {
            path.move(to: p(-0.02, 0.84))
            path.addCurve(to: p(1.03, 0.24), control1: p(0.43, 1.17), control2: p(0.82, 0.75))
        } else {
            path.move(to: p(-0.03, 0.65))
            path.addCurve(to: p(1.05, 0.82), control1: p(0.37, 1.19), control2: p(0.68, 0.58))
        }
        path.addLine(to: p(1.06, 1.1))
        path.addLine(to: p(-0.05, 1.1))
        path.closeSubpath()
        return path
    }
}
public struct SetupAtmosphere: View {
    public init() {}
    @Environment(\.colorScheme) var scheme
    public var body: some View {
        let night = scheme == .dark
        let colors = (night ? [0x19343c, 0x101923, 0x102636] : [0xdaf5f6, 0xf7faff, 0xcfebfc]).map {
            Color.hex($0)
        }
        ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(
                colors: [night ? .indigo.opacity(0.14) : .white.opacity(0.85), .clear],
                center: UnitPoint(x: 0.53, y: 0.34), startRadius: 0, endRadius: 540)
            ForEach(0..<3, id: \.self) { i in
                let tint: [Color] = [.blue, .mint, .teal]
                let shape = SetupWave(n: i)
                shape.fill(
                    LinearGradient(
                        colors: [tint[i].opacity(night ? 0.17 : 0.22), .clear, tint[i].opacity(0.26)],
                        startPoint: .leading, endPoint: .trailing))
                shape.stroke(.white.opacity(night ? 0.13 : 0.66), lineWidth: 1)
            }
        }.ignoresSafeArea().accessibilityHidden(true)
    }
}
public struct SetupTag: View {
    let text: String
    public init(_ s: String) { text = s }
    public var body: some View {
        Text(text).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).padding(
            .horizontal, 10
        ).padding(.vertical, 5).soft(12)
    }
}
public struct SetupRowButton<Body: View>: View {
    let action: () -> Void
    let content: Body
    @State private var over = false
    public init(_ action: @escaping () -> Void, @ViewBuilder content: () -> Body) {
        self.action = action
        self.content = content()
    }
    public var body: some View {
        Button(action: action) { content.contentShape(.rect) }
            .buttonStyle(.plain)
            .setupButtonPointer()
            .background(.primary.opacity(over ? 0.066 : 0), in: .rect(cornerRadius: 11))
            .onHover { over = $0 }
    }
}

public struct SetupChoice<Contents: View>: View {
    let label: String
    let selected: Bool
    let accent: Color
    let height: CGFloat
    let action: () -> Void
    let content: Contents

    public init(_ label: String, selected: Bool, accent: Color = .accentColor, height: CGFloat = 72,
                action: @escaping () -> Void, @ViewBuilder content: () -> Contents) {
        self.label = label
        self.selected = selected
        self.accent = accent
        self.height = height
        self.action = action
        self.content = content()
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                content
                Spacer(minLength: 6)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(selected ? accent : Color.secondary.opacity(0.45))
            }.padding(.leading, 17).padding(.trailing, 22)
                .frame(height: height)
                .contentShape(.rect(cornerRadius: 21)).paper(21, active: true)
                .overlay(
                    RoundedRectangle(cornerRadius: 21).strokeBorder(
                        accent.opacity(selected ? 0.8 : 0), lineWidth: 1.8
                    ).allowsHitTesting(false))
        }.buttonStyle(.plain).setupButtonPointer().accessibilityLabel(label).accessibilityAddTraits(
            selected ? .isSelected : [])
    }

}
#endif
