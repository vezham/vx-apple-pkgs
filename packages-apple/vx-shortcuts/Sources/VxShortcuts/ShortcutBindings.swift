#if os(macOS)
import AppKit
import SwiftUI

/// Overrides use stable identifiers, including when a target is currently hidden.
public enum ShortcutBindings {
    @MainActor
    public static func applyKey(_ combo: KeyCombo?, to item: NSMenuItem) {
        let key = combo.map { String($0.keyboardShortcut.key.character) } ?? ""
        let flags = combo?.modifiers ?? []
        var modifiers: NSEvent.ModifierFlags = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if item.keyEquivalent != key { item.keyEquivalent = key }
        if item.keyEquivalentModifierMask != modifiers { item.keyEquivalentModifierMask = modifiers }
    }

    public static func numbered(index: Int, modifiers: KeyCombo.Modifiers) -> [KeyCombo] {
        (0..<9).contains(index) ? [KeyCombo(String(index + 1), modifiers)] : []
    }

    public static func assign<ID: Hashable>(_ combo: KeyCombo?, to target: ID, among targets: [ID],
                                             defaults: [KeyCombo], followsDefaults: Bool,
                                             keys: (ID) -> [KeyCombo],
                                             overrides: inout [ID: [KeyCombo]]) -> ID? {
        var taken: ID?
        if let combo {
            for owner in targets where owner != target && keys(owner).contains(combo) {
                overrides[owner] = keys(owner).filter { $0 != combo }
                taken = owner
            }
            for (id, previous) in overrides where id != target && previous.contains(combo) {
                overrides[id] = previous.filter { $0 != combo }
            }
        }
        let assigned = combo.map { [$0] } ?? []
        overrides[target] = followsDefaults && assigned == defaults ? nil : assigned
        return taken
    }

    public static func reset<ID: Hashable>(_ target: ID, defaults: [KeyCombo],
                                           overrides: inout [ID: [KeyCombo]]) {
        for (id, keys) in overrides where id != target && !Set(keys).isDisjoint(with: defaults) {
            overrides[id] = keys.filter { !defaults.contains($0) }
        }
        overrides[target] = nil
    }
}

public struct ShortcutPresetPicker<Preset: Hashable & Identifiable>: View {
    let presets: [Preset]
    let selection: Binding<Preset>
    let title: (Preset) -> String
    let summary: String

    public init(_ presets: [Preset], selection: Binding<Preset>, title: @escaping (Preset) -> String, summary: String) {
        self.presets = presets
        self.selection = selection
        self.title = title
        self.summary = summary
    }

    public var body: some View {
        VStack(spacing: 8) {
            Picker("Preset", selection: selection) {
                ForEach(presets) { Text(title($0)).tag($0) }
            }
            .id("Preset")
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.large)
            .fixedSize()
            Text(summary)
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 360)
        }
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }
}

/// Stable, explicit preference keys let a host retain an existing settings format.
public struct ShortcutPreferences {
    private let defaults: UserDefaults
    private let presetKey: String
    private let overridesKey: String

    public init(defaults: UserDefaults = .standard, presetKey: String, overridesKey: String) {
        self.defaults = defaults
        self.presetKey = presetKey
        self.overridesKey = overridesKey
    }

    public var preset: String? { defaults.string(forKey: presetKey) }
    public var overrides: [String: [KeyCombo]] {
        guard let data = defaults.data(forKey: overridesKey) else { return [:] }
        return (try? JSONDecoder().decode([String: [KeyCombo]].self, from: data)) ?? [:]
    }

    public func save(preset: String, overrides: [String: [KeyCombo]]) {
        guard let data = try? JSONEncoder().encode(overrides) else { return }
        defaults.set(preset, forKey: presetKey)
        defaults.set(data, forKey: overridesKey)
    }
}
#endif
