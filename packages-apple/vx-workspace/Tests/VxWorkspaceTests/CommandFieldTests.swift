#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import VxWorkspace

@Test @MainActor func editorSpaceFormAndCommands() {
    _ = NSApplication.shared
    _ = WorkspaceSpaceForm(name: .constant("Notebook"), details: "Group your notes.",
                           create: {}, cancel: {}) { Image(systemName: "book") }

    var moves: [Int] = []
    var changed = ""
    var submitted = ""
    var cancelled = false
    let field = WorkspaceCommandField(
        placeholder: "Find a note",
        onChange: { text, _ in changed = text },
        onMove: { moves.append($0); return true },
        onSubmit: { submitted = $0 },
        onCancel: { cancelled = true }
    )
    let coordinator = field.makeCoordinator()
    coordinator.parent = field
    let control = NSTextField()
    let editor = NSTextView()
    let caption = WorkspaceCompletion(typed: "📓", completion: " Notes")
    editor.string = caption.fullText
    editor.setSelectedRange(NSRange(location: caption.typed.utf16.count, length: caption.completion.utf16.count))
    func key(_ selector: Selector) -> Bool {
        coordinator.control(control, textView: editor, doCommandBy: selector)
    }
    #expect(key(#selector(NSResponder.insertTab(_:))))
    #expect(changed == caption.fullText)
    #expect(editor.selectedRange() == NSRange(location: caption.fullText.utf16.count, length: 0))
    #expect(!key(#selector(NSResponder.insertTab(_:))))
    #expect(key(#selector(NSResponder.moveDown(_:))))
    #expect(key(#selector(NSResponder.moveUp(_:))))
    #expect(moves == [1, -1])
    #expect(!key(#selector(NSResponder.moveLeft(_:))))
    #expect(key(#selector(NSResponder.insertNewline(_:))))
    #expect(submitted == caption.fullText)
    #expect(key(#selector(NSResponder.cancelOperation(_:))))
    #expect(cancelled)
}
#endif
