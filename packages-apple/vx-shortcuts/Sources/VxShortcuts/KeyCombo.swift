#if os(macOS)
import AppKit
import SwiftUI

/// One shortcut: a key and its modifiers, as saved and as shown ("⌥⌘↓").
public struct KeyCombo: Codable, Hashable, Sendable {
    public struct Modifiers: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let command = Modifiers(rawValue: 1)
        public static let shift = Modifiers(rawValue: 2)
        public static let option = Modifiers(rawValue: 4)
        public static let control = Modifiers(rawValue: 8)
    }

    /// A character ("t", "[", ".") or a named key ("tab", "left", "down", "return", "delete", "space").
    public var key: String
    public var modifiers: Modifiers

    public init(_ key: String, _ modifiers: Modifiers = .command) {
        self.key = key
        self.modifiers = modifiers
    }

    /// The key pressed, read the same way whatever the keyboard layout's shift does to it, so
    /// ⇧⌘] is "]" with shift rather than "}".
    public init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var m: Modifiers = []
        if flags.contains(.command) { m.insert(.command) }
        if flags.contains(.shift) { m.insert(.shift) }
        if flags.contains(.option) { m.insert(.option) }
        if flags.contains(.control) { m.insert(.control) }
        let shortcutCharacters = KeyLayout.shortcut(
            event.keyCode, flags: flags,
            typed: event.characters(byApplyingModifiers: [])
        ).lowercased()
        if let named = Self.namedKeyCodes[event.keyCode] {
            key = named
        } else if let ch = shortcutCharacters.first,
                  shortcutCharacters.count == 1, !ch.isWhitespace, !ch.isNewline,
                  ch.unicodeScalars.first.map({ $0.value < 0xF700 }) == true {
            key = String(ch)
        } else {
            return nil
        }
        modifiers = m
    }

    private static let namedKeyCodes: [UInt16: String] = [
        48: "tab", 123: "left", 124: "right", 125: "down", 126: "up",
        36: "return", 76: "return", 51: "delete", 49: "space", 53: "escape", 111: "f12",
    ]

    public var display: String {
        var s = ""
        if modifiers.contains(.control) { s += "⌃" }
        if modifiers.contains(.option) { s += "⌥" }
        if modifiers.contains(.shift) { s += "⇧" }
        if modifiers.contains(.command) { s += "⌘" }
        let glyphs = ["tab": "⇥", "left": "←", "right": "→", "up": "↑", "down": "↓",
                      "return": "↩", "delete": "⌫", "space": "Space", "escape": "⎋", "f12": "F12"]
        return s + (glyphs[key] ?? key.uppercased())
    }

    public var keyboardShortcut: KeyboardShortcut {
        let named: [String: KeyEquivalent] = [
            "tab": .tab, "left": .leftArrow, "right": .rightArrow, "up": .upArrow, "down": .downArrow,
            "return": .return, "delete": .delete, "space": .space, "escape": .escape,
            "f12": KeyEquivalent(Character(UnicodeScalar(NSF12FunctionKey)!)),
        ]
        var m: EventModifiers = []
        if modifiers.contains(.command) { m.insert(.command) }
        if modifiers.contains(.shift) { m.insert(.shift) }
        if modifiers.contains(.option) { m.insert(.option) }
        if modifiers.contains(.control) { m.insert(.control) }
        return KeyboardShortcut(named[key] ?? KeyEquivalent(Character(key)), modifiers: m)
    }
}
#endif
