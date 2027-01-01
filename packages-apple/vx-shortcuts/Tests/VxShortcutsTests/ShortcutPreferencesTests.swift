#if os(macOS)
import XCTest
import VxShortcuts

final class ShortcutPreferencesTests: XCTestCase {
    func testStableAssignmentsAndReset() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let prefs = ShortcutPreferences(defaults: defaults, presetKey: "preset", overridesKey: "keys")
        let key = KeyCombo("n")
        var custom = ["hidden": [key, KeyCombo("w")]]
        let owner = ShortcutBindings.assign(key, to: "page", among: ["new", "page"],
                                          defaults: [key], followsDefaults: false,
                                          keys: { _ in [key] }, overrides: &custom)
        XCTAssertEqual(owner, "new")
        XCTAssertEqual(custom, ["hidden": [KeyCombo("w")], "new": [], "page": [key]])
        prefs.save(preset: "notes", overrides: custom)
        XCTAssertEqual(prefs.overrides, custom)
        XCTAssertEqual(prefs.preset, "notes")
        ShortcutBindings.reset("new", defaults: [key], overrides: &custom)
        XCTAssertNil(custom["new"])
        XCTAssertEqual(custom["page"], [])
        XCTAssertEqual(ShortcutBindings.numbered(index: 8, modifiers: .control), [KeyCombo("9", .control)])
        XCTAssertTrue(ShortcutBindings.numbered(index: 9, modifiers: .command).isEmpty)
    }
}
#endif
