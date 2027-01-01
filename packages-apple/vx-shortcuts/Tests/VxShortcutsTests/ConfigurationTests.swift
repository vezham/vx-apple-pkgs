#if os(macOS)
import Testing
import VxShortcuts

@Test func dynamicShortcutDefaultsAndHiddenOverrides() {
    let key = KeyCombo("2")
    let ids = ["create", "item"]
    var config = ShortcutConfiguration(overrides: ["hidden": [key]])
    #expect(config.keys(for: "item", defaults: [key]).isEmpty)
    config.assign(key, to: "item", among: ids, id: \.self, followsDefaults: false) { _ in [key] }
    #expect(config.overrides["hidden"] == [])
    #expect(config.keys(for: "item", defaults: [KeyCombo("4")]) == [key])
    let owner = config.assign(key, to: "create", among: ids, id: \.self) { _ in [key] }
    #expect(owner == "item")
    #expect(config.overrides["create"] == nil)
    #expect(config.overrides["item"] == [])
    config.reset("item", defaults: [key])
    #expect(config.overrides["item"] == nil)
}
#endif
