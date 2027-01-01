#if os(macOS)
import SwiftUI

/// Hosts supply the request context and decide what an approval grants.
public struct AgentPermissionCard<Icon: View, Context: View>: View {
    let headline: String
    let detail: String
    let icon: Icon
    let context: Context
    let answer: (Bool) -> Void

    public init(headline: String, detail: String, answer: @escaping (Bool) -> Void,
                @ViewBuilder icon: () -> Icon, @ViewBuilder context: () -> Context) {
        self.headline = headline
        self.detail = detail
        self.answer = answer
        self.icon = icon()
        self.context = context()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                icon
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "hand.raised.circle.fill").font(.system(size: 9)).foregroundStyle(.white, .orange).offset(x: 3, y: 3)
                    }
                Text(headline).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            }
            context
            Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Don't Allow") { answer(false) }
                Button("Allow") { answer(true) }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.small)
        }
        .padding(10)
        .background(.orange.opacity(0.08), in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.orange.opacity(0.25)))
    }

}
#endif
