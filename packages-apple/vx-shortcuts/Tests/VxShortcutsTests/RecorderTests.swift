#if os(macOS)
import AppKit
import Testing
@testable import VxShortcuts

@Test @MainActor func recorderHonoursCancellationAndAppOverrides() throws {
    func input(_ code: UInt16, _ flags: NSEvent.ModifierFlags = [],
               standalone: Set<KeyCombo> = []) throws -> ShortcutRecorder.Input {
        let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags,
            timestamp: 0, windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
            isARepeat: false, keyCode: code))
        return ShortcutRecorder.input(for: event, reserved: KeyCombo.reserved, standalone: standalone)
    }
    #expect(try input(53) == .cancel)
    #expect(try input(51) == .clear)
    #expect(try input(117) == .clear)
    #expect(try input(111) == .invalid)
    let inspector = KeyCombo("f12", [])
    #expect(try input(111, standalone: [inspector]) == .assign(inspector))
    #expect(try input(48, .command) == .reserved(KeyCombo("tab"), "Switch Apps"))
    #expect(try input(123, .control) == .assign(KeyCombo("left", .control)))
}
#endif
