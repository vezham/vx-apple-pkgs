#if os(macOS)
import SwiftUI
import AppKit

public struct AgentSetup: View {
    let fullText: String
    let token: String
    @State private var revealed = false
    @State private var copied = false
    public init(configuration: String, token: String) {
        self.fullText = configuration
        self.token = token
    }

    private var maskedText: String {
        guard !token.isEmpty, fullText.contains(token) else { return "••••••••••••" }
        return fullText.replacingOccurrences(of: token, with: String(repeating: "•", count: 12))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(revealed ? fullText : maskedText)
                .font(.system(size: 11, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(revealed ? nil : 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(.primary.opacity(0.05), in: .rect(cornerRadius: 7))
            HStack(spacing: 8) {
                Button(copied ? "Copied" : "Copy") {
                    NSPasteboard.general.clearContents()
                    let success = NSPasteboard.general.setString(fullText, forType: .string)
                    withAnimation(.snappy) { copied = success }
                }
                .controlSize(.small)
                Button(revealed ? "Hide Token" : "Show Token") { withAnimation(.snappy) { revealed.toggle() } }
                    .controlSize(.small)
            }
        }
        .onChange(of: fullText) { copied = false; revealed = false }
        .onChange(of: token) { copied = false; revealed = false }
        .disabled(fullText.isEmpty)
    }
}

/// The app controls the activity payload and its retention.
public protocol AgentEvent: Identifiable {
    var caller: String { get }
    var at: Date { get }
}

public struct AgentSession<Event: AgentEvent>: Identifiable {
    public var id: Event.ID { entries[0].id }
    public var caller: String { entries[0].caller }
    public var at: Date { entries[0].at }
    public let entries: [Event]

    private init(_ entries: [Event]) { self.entries = entries }

    /// Expects newest first. A different caller always starts a separate group.
    public static func runs(_ activity: [Event], maximumGap: TimeInterval = 120) -> [Self] {
        var runs: [Self] = []
        var current: [Event] = []
        for event in activity {
            if let last = current.last, last.caller != event.caller || last.at.timeIntervalSince(event.at) > maximumGap {
                runs.append(Self(current))
                current = []
            }
            current.append(event)
        }
        if !current.isEmpty { runs.append(Self(current)) }
        return runs
    }
}
#endif
