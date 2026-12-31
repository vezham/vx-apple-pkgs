#if os(macOS)
import Foundation
import Testing
import VxShortcuts

@Test func keyComboKeepsExistingBindings() throws {
    let binding = try JSONDecoder().decode(KeyCombo.self, from: Data(#"{"key":"left","modifiers":15}"#.utf8))
    #expect(binding == KeyCombo("left", [.command, .shift, .control, .option]))
    #expect(binding.display == "⌃⌥⇧⌘←")
    #expect(KeyCombo("a").display == "⌘A")
}
#endif
