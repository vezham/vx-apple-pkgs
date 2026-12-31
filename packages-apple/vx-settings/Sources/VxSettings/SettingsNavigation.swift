import Foundation

/// Keep a search (including its scope) in history as one visit, not one per keystroke.
public struct SettingsNavigation: Sendable {
    public struct Page: Equatable, Sendable {
        public var pane: String
        public var query = ""
        public var scope: String?
        public var target: String?

        public var searching: Bool { query.contains { !$0.isWhitespace } }
        public var showingResults: Bool { searching && target == nil }
    }

    public private(set) var page: Page
    private var previous: [Page] = []
    private var next: [Page] = []
    public var canGoBack: Bool { !previous.isEmpty }
    public var canGoForward: Bool { !next.isEmpty }

    public init(pane: String, parent: String? = nil) {
        page = Page(pane: pane)
        // A restored detail page still needs a way back to its category.
        if let parent { previous = [Page(pane: parent)] }
    }

    public mutating func open(_ pane: String, target: String? = nil) {
        visit(Page(pane: pane, target: target))
    }

    public mutating func search(_ query: String) {
        if !query.contains(where: { !$0.isWhitespace }) {
            clearSearch()
        } else if page.searching {
            page.query = query
            page.scope = nil
            page.target = nil
            next.removeAll()
        } else {
            visit(Page(pane: page.pane, query: query))
        }
    }

    public mutating func filter(_ scope: String?) {
        page.scope = scope
        page.target = nil
        next.removeAll()
    }

    public mutating func showResult(in pane: String, target: String) {
        visit(Page(pane: pane, query: page.query, scope: page.scope, target: target))
    }

    public mutating func clearSearch() {
        while page.searching && canGoBack { back() }
    }

    public mutating func back() {
        guard let last = previous.popLast() else { return }
        next.append(page)
        page = last
    }

    public mutating func forward() {
        guard let first = next.popLast() else { return }
        previous.append(page)
        page = first
    }

    private mutating func visit(_ destination: Page) {
        guard destination != page else { return }
        previous.append(page)
        next.removeAll()
        page = destination
    }
}
