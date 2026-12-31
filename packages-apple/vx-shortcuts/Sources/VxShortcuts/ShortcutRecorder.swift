#if os(macOS)
import AppKit
import SwiftUI

extension KeyCombo {
    /// Common editing and system shortcuts. Apps can supply a different reserved set.
    public static let reserved: [KeyCombo: String] = {
        var r: [KeyCombo: String] = [:]
        for (k, name) in [("c", "Copy"),
                          ("v", "Paste"), ("x", "Cut"), ("z", "Undo"), ("a", "Select All"), ("`", "Cycle Windows"),
                          ("tab", "Switch Apps")] {
            r[KeyCombo(k)] = name
        }
        r[KeyCombo("z", [.command, .shift])] = "Redo"
        return r
    }()
}

/// Keyboard recording for a single action. The client owns conflict resolution and storage.
public struct ShortcutRecorder: View {
    enum Input: Equatable {
        case cancel
        case clear
        case invalid
        case reserved(KeyCombo, String)
        case assign(KeyCombo)
    }

    private let title: String
    private let keys: [KeyCombo]
    private let reserved: [KeyCombo: String]
    private let standalone: Set<KeyCombo>
    private let onReserved: (String) -> Void
    private let onChange: (KeyCombo?) -> Void
    @State private var monitor: Any?

    public init(_ title: String, keys: [KeyCombo], reserved: [KeyCombo: String] = KeyCombo.reserved,
                standalone: Set<KeyCombo> = [], onReserved: @escaping (String) -> Void = { _ in NSSound.beep() },
                onChange: @escaping (KeyCombo?) -> Void) {
        self.title = title
        self.keys = keys
        self.reserved = reserved
        self.standalone = standalone
        self.onReserved = onReserved
        self.onChange = onChange
    }

    private var label: String {
        if monitor != nil { return "Type Shortcut" }
        return keys.isEmpty ? "None" : keys.map(\.display).joined(separator: "  ")
    }

    public var body: some View {
        Button { monitor == nil ? start() : stop() } label: {
            Text(label)
                .foregroundStyle(monitor != nil || keys.isEmpty ? .secondary : .primary)
                .frame(minWidth: 96)
        }
        .buttonStyle(.bordered)
        .tint(monitor != nil ? .accentColor : nil)
        .accessibilityLabel("\(title) shortcut")
        .accessibilityValue(label)
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    static func input(for event: NSEvent, reserved: [KeyCombo: String], standalone: Set<KeyCombo>) -> Input {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if flags.isEmpty, event.keyCode == 53 { return .cancel }
        if flags.isEmpty, event.keyCode == 51 || event.keyCode == 117 { return .clear }
        guard let combo = KeyCombo(event: event),
              !combo.modifiers.isDisjoint(with: [.command, .control]) || standalone.contains(combo) else { return .invalid }
        if let owner = reserved[combo] { return .reserved(combo, owner) }
        return .assign(combo)
    }

    private func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            switch Self.input(for: event, reserved: reserved, standalone: standalone) {
            case .cancel: break
            case .clear: onChange(nil)
            case .invalid: NSSound.beep(); return nil
            case .reserved(let combo, let owner): onReserved("\(combo.display) is kept for \(owner)")
            case .assign(let combo): onChange(combo)
            }
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
#endif
