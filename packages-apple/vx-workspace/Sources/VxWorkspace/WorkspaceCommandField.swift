#if os(macOS)
import AppKit
import SwiftUI

/// Completion text only. The host keeps the underlying command or suggestion.
public struct WorkspaceCompletion: Equatable, Sendable {
    public let typed: String
    public let completion: String
    public var fullText: String { typed + completion }

    public init(typed: String, completion: String) {
        self.typed = typed
        self.completion = completion
    }
}

/// An NSTextField, for what SwiftUI's TextField can't do: inline completion with the tail selected,
/// and arrow keys, Return and Escape handled before the field sees them.
public struct WorkspaceCommandField: NSViewRepresentable {
    /// Optional contextual action next to Paste. The host validates the current pasteboard.
    @MainActor
    public struct PasteAction {
        let title: String
        let isAvailable: (NSPasteboard) -> Bool
        let perform: (NSPasteboard) -> Void

        public init(title: String, isAvailable: @escaping (NSPasteboard) -> Bool,
                    perform: @escaping (NSPasteboard) -> Void) {
            self.title = title
            self.isAvailable = isAvailable
            self.perform = perform
        }
    }

    let initialText: String
    let placeholder: String
    let inline: WorkspaceCompletion?
    let isSearchPanel: Bool
    let focusRequest: Int
    var onMount: ((NSTextField) -> Void)?
    let onChange: (String, Bool) -> Void
    /// True when moving released an automatically selected completion.
    let onMove: (Int) -> Bool
    /// ← and →: true when handled (⌘K's tool row), false to leave them to the field.
    let onHorizontal: (Int) -> Bool
    let onTab: () -> Bool
    let onSubmit: (String) -> Void
    let onShiftSubmit: (String) -> Bool
    let pasteAction: PasteAction?
    let onPreview: (String) -> Bool
    let onCancel: () -> Void

    public init(initialText: String = "", placeholder: String, inline: WorkspaceCompletion? = nil,
                isSearchPanel: Bool = false, focusRequest: Int = 0, onMount: ((NSTextField) -> Void)? = nil,
                onChange: @escaping (String, Bool) -> Void, onMove: @escaping (Int) -> Bool,
                onHorizontal: @escaping (Int) -> Bool = { _ in false }, onTab: @escaping () -> Bool = { false },
                onSubmit: @escaping (String) -> Void, onShiftSubmit: @escaping (String) -> Bool = { _ in false },
                pasteAction: PasteAction? = nil, onPreview: @escaping (String) -> Bool = { _ in false },
                onCancel: @escaping () -> Void) {
        self.initialText = initialText
        self.placeholder = placeholder
        self.inline = inline
        self.isSearchPanel = isSearchPanel
        self.focusRequest = focusRequest
        self.onMount = onMount
        self.onChange = onChange
        self.onMove = onMove
        self.onHorizontal = onHorizontal
        self.onTab = onTab
        self.onSubmit = onSubmit
        self.onShiftSubmit = onShiftSubmit
        self.pasteAction = pasteAction
        self.onPreview = onPreview
        self.onCancel = onCancel
    }

    public func makeCoordinator() -> Coordinator { Coordinator() }

    public func makeNSView(context: Context) -> FocusingField {
        let field = FocusingField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        let font = NSFont.systemFont(ofSize: isSearchPanel ? 24 : 17)
        field.font = font
        if isSearchPanel {
            field.placeholderAttributedString = NSAttributedString(string: placeholder, attributes: [
                .font: font, .foregroundColor: NSColor.labelColor.withAlphaComponent(0.64)
            ])
        } else {
            field.placeholderString = placeholder
        }
        field.stringValue = initialText
        field.lineBreakMode = .byTruncatingTail
        field.cell?.usesSingleLineMode = true
        field.onMount = onMount
        field.delegate = context.coordinator
        field.pasteAction = pasteAction
        context.coordinator.parent = self
        context.coordinator.typed = initialText
        return field
    }

    public func updateNSView(_ field: FocusingField, context: Context) {
        context.coordinator.parent = self
        field.pasteAction = pasteAction
        context.coordinator.applyInline(inline, to: field)
        if context.coordinator.lastFocusRequest != focusRequest {
            context.coordinator.lastFocusRequest = focusRequest
            DispatchQueue.main.async { [weak field] in
                guard let field else { return }
                field.window?.makeFirstResponder(field)
            }
        }
    }

    public final class FocusingField: NSTextField {
        public override class var cellClass: AnyClass? {
            get { FieldCell.self }
            set {}
        }
        var onMount: ((NSTextField) -> Void)?
        public var pasteAction: PasteAction?
        public var pasteboard: NSPasteboard = .general
        fileprivate lazy var editor: Editor = {
            let editor = Editor(frame: .zero)
            editor.isFieldEditor = true
            editor.field = self
            return editor
        }()

        public override func menu(for event: NSEvent) -> NSMenu? {
            if pasteAction != nil, currentEditor() == nil { window?.makeFirstResponder(self) }
            return (currentEditor() as? Editor)?.menu(for: event) ?? super.menu(for: event)
        }

        public override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            onMount?(self)
            window.makeFirstResponder(self)
            currentEditor()?.selectAll(nil)
        }
    }

    public final class FieldCell: NSTextFieldCell {
        public override func fieldEditor(for controlView: NSView) -> NSTextView? {
            (controlView as? FocusingField)?.editor ?? super.fieldEditor(for: controlView)
        }
    }

    public final class Editor: NSTextView {
        weak var field: FocusingField?

        public override func menu(for event: NSEvent) -> NSMenu? {
            guard let native = super.menu(for: event) else { return nil }
            guard let field, field.currentEditor() === self, let action = field.pasteAction,
                  action.isAvailable(field.pasteboard), let menu = native.copy() as? NSMenu else { return native }
            let item = NSMenuItem(title: action.title, action: #selector(performPasteAction(_:)), keyEquivalent: "")
            item.target = self
            if let index = menu.items.firstIndex(where: { $0.action == #selector(NSText.paste(_:)) }) {
                menu.insertItem(item, at: index + 1)
            } else { menu.addItem(item) }
            return menu
        }

        @objc private func performPasteAction(_ sender: NSMenuItem) {
            guard let field, field.currentEditor() === self, let action = field.pasteAction,
                  action.isAvailable(field.pasteboard) else { return }
            action.perform(field.pasteboard)
        }
    }

    @MainActor
    public final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: WorkspaceCommandField?
        /// What the user typed, without the completion.
        var typed = ""
        private var lastInline: WorkspaceCompletion?
        var lastFocusRequest = 0

        public func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            let text = field.stringValue
            let inserted = text.count > typed.count && text.hasPrefix(typed)
            typed = text
            lastInline = nil
            parent?.onChange(text, inserted)
        }

        /// Shows the completion after what was typed, selected so the next key replaces it.
        func applyInline(_ inline: WorkspaceCompletion?, to field: NSTextField) {
            guard let inline, inline != lastInline, inline.typed == typed, !inline.completion.isEmpty,
                  let editor = field.currentEditor() as? NSTextView,
                  !editor.hasMarkedText(), editor.selectedRange().location == (typed as NSString).length else { return }
            lastInline = inline
            field.stringValue = inline.fullText
            editor.setSelectedRange(NSRange(location: (typed as NSString).length, length: (inline.completion as NSString).length))
        }

        public func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard !textView.hasMarkedText() else { return false }
            if let event = NSApp.currentEvent, event.type == .keyDown, [36, 76].contains(event.keyCode),
               event.modifierFlags.intersection([.shift, .command, .option, .control]) == .shift {
                if parent?.onShiftSubmit(typed) != true { parent?.onSubmit(textView.string) }
                return true
            }
            switch selector {
            case #selector(NSResponder.moveDown(_:)): _ = parent?.onMove(1); return true
            case #selector(NSResponder.moveUp(_:)):
                if parent?.onMove(-1) == true, let inline = lastInline, textView.string == inline.fullText {
                    textView.string = typed
                    textView.setSelectedRange(NSRange(location: (typed as NSString).length, length: 0))
                    lastInline = nil
                }
                return true
            case #selector(NSResponder.moveLeft(_:)): return parent?.onHorizontal(-1) ?? false
            case #selector(NSResponder.moveRight(_:)): return parent?.onHorizontal(1) ?? false
            case #selector(NSResponder.insertNewline(_:)): parent?.onSubmit(textView.string); return true
            case #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)): return parent?.onPreview(textView.string) ?? false
            case #selector(NSResponder.cancelOperation(_:)): parent?.onCancel(); return true
            case #selector(NSResponder.deleteWordBackward(_:)),
                 #selector(NSResponder.deleteToBeginningOfLine(_:)):
                // Remove only our selected completion before applying the user's delete
                // command to the typed text. Ordinary selections keep AppKit's behavior.
                let selection = textView.selectedRange()
                guard let inline = lastInline, textView.string == inline.fullText,
                      selection.location == (inline.typed as NSString).length,
                      selection.length == (inline.completion as NSString).length,
                      selection.length > 0 else { return false }
                textView.delete(nil)
                if selector == #selector(NSResponder.deleteWordBackward(_:)) {
                    textView.deleteWordBackward(nil)
                } else {
                    textView.deleteToBeginningOfLine(nil)
                }
                return true
            case #selector(NSResponder.insertTab(_:)):
                // Tab accepts the inline completion.
                if textView.selectedRange().length > 0 {
                    textView.setSelectedRange(NSRange(location: (textView.string as NSString).length, length: 0))
                    typed = textView.string
                    parent?.onChange(typed, true)
                    return true
                }
                return parent?.onTab() ?? false
            default: return false
            }
        }
    }
}
#endif
