#if os(macOS)
import SwiftUI

/// A missing binding follows its default. An explicit empty binding stays unassigned.
/// Dynamic targets (for example, numbered spaces) can keep a key even if it currently
/// matches the default, so reordering the collection does not silently change it.
public struct ShortcutConfiguration {
    public private(set) var overrides: [String: [KeyCombo]]

    public init(overrides: [String: [KeyCombo]] = [:]) { self.overrides = overrides }

    public func keys(for id: String, defaults: @autoclosure () -> [KeyCombo]) -> [KeyCombo] {
        overrides[id] ?? defaults().filter { key in !overrides.values.contains { $0.contains(key) } }
    }

    @discardableResult
    public mutating func assign<Target>(_ key: KeyCombo?, to target: Target, among targets: [Target],
                                        id: KeyPath<Target, String>, followsDefaults: Bool = true,
                                        defaults: (Target) -> [KeyCombo]) -> Target? {
        let lookup = Dictionary(targets.map { ($0[keyPath: id], $0) }, uniquingKeysWith: { first, _ in first })
        let current = self
        let taken = ShortcutBindings.assign(key, to: target[keyPath: id], among: targets.map { $0[keyPath: id] },
                                            defaults: defaults(target), followsDefaults: followsDefaults,
                                            keys: { key in
            guard let item = lookup[key] else { return [] }
            return current.keys(for: key, defaults: defaults(item))
        }, overrides: &overrides)
        return taken.flatMap { lookup[$0] }
    }

    public mutating func reset(_ id: String, defaults: [KeyCombo]) {
        ShortcutBindings.reset(id, defaults: defaults, overrides: &overrides)
    }

    public mutating func remove(_ id: String) { overrides[id] = nil }
}

public protocol WorkspaceShortcutCommand: RawRepresentable, CaseIterable, Hashable where RawValue == String {
    var title: String { get }
    var key: KeyCombo { get }
}

/// Apps own their command IDs, display strings and defaults. Preferences stay in the host's suite.
@MainActor @Observable
public final class WorkspaceShortcutStore<Command: WorkspaceShortcutCommand> {
    private let preferences: ShortcutPreferences
    private var configuration: ShortcutConfiguration
    public var overrides: [String: [KeyCombo]] { configuration.overrides }

    public init(defaults: UserDefaults = .standard, presetKey: String = "keyboard.preset",
                overridesKey: String = "keyboard.overrides") {
        let preferences = ShortcutPreferences(defaults: defaults, presetKey: presetKey, overridesKey: overridesKey)
        self.preferences = preferences
        configuration = ShortcutConfiguration(overrides: preferences.overrides)
    }

    public func keys(_ command: Command) -> [KeyCombo] {
        configuration.keys(for: command.rawValue, defaults: [command.key])
    }

    public func shortcut(_ command: Command) -> KeyboardShortcut? { keys(command).first?.keyboardShortcut }

    public func assign(_ key: KeyCombo?, to command: Command) -> String? {
        let owner = configuration.assign(key, to: command, among: Array(Command.allCases), id: \.rawValue) { [$0.key] }
        preferences.save(preset: "standard", overrides: overrides)
        return owner?.title
    }

    public func save(_ values: [String: [KeyCombo]]) {
        configuration = ShortcutConfiguration(overrides: values)
        preferences.save(preset: "standard", overrides: values)
    }
}

public struct WorkspaceShortcutEditor<Command: WorkspaceShortcutCommand>: View {
    private let shortcuts: WorkspaceShortcutStore<Command>
    private let reserved: [KeyCombo: String]

    public init(_ shortcuts: WorkspaceShortcutStore<Command>, reserved: [KeyCombo: String] = [:]) {
        self.shortcuts = shortcuts
        self.reserved = Self.standardReserved.merging(reserved) { current, _ in current }
    }
    @State private var message: String?
    private static var standardReserved: [KeyCombo: String] { KeyCombo.reserved.merging([
        KeyCombo("q"): "Quit", KeyCombo("w"): "Close", KeyCombo(","): "Settings",
        KeyCombo("h"): "Hide", KeyCombo("m"): "Minimize", KeyCombo("f"): "Find",
        KeyCombo("["): "Back", KeyCombo("]"): "Forward"
    ]) { existing, _ in existing } }

    public var body: some View {
        Form {
            Section("Workspace") {
                ForEach(Array(Command.allCases), id: \.self) { command in
                    LabeledContent(command.title) {
                        ShortcutRecorder(command.title, keys: shortcuts.keys(command), reserved: reserved,
                                         onReserved: { message = $0 }) { key in
                            message = shortcuts.assign(key, to: command).map { "Reassigned from \($0)." }
                        }
                    }.id(command.title)
                }
            }
            if let message { Text(message).foregroundStyle(.secondary) }
            Button("Restore Defaults") { shortcuts.save([:]); message = nil }
                .disabled(shortcuts.overrides.isEmpty)
        }.formStyle(.grouped)
    }
}
#endif
