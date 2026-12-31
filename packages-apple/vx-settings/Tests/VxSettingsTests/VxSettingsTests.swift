import Testing
import VxSettings

@Test func nestedSearchPreservesScopeAndBranches() {
    var state = SettingsNavigation(pane: "updates", parent: "general")
    state.search("aut")
    state.search("automatic")
    state.filter("updates")
    state.showResult(in: "updates", target: "download")
    #expect(state.page.target == "download")
    state.back()
    #expect(state.page.showingResults && state.page.scope == "updates")
    state.forward()
    #expect(state.page.target == "download")
    state.search(" ")
    #expect(!state.page.searching && state.page.pane == "updates")
    state.back()
    #expect(state.page.pane == "general" && !state.canGoBack)
    state.open("privacy")
    #expect(!state.canGoForward)
    state.open("privacy")
    state.back()
    #expect(state.page.pane == "general")
}

@Test func searchIndexesNestedLabelsAliasesAndRootScopes() {
    struct Pane {
        let name: String
        var items: [String] = []
        var children: [Pane] = []
    }
    let leaf = Pane(name: "Updates", items: ["Install", "Install"])
    let root = Pane(name: "General", children: [Pane(name: "System", children: [leaf])])
    let index = SettingsSearchIndex(categories: [root, Pane(name: "Other", items: ["Install"])],
                                    id: \.name, title: \.name, items: \.items, children: \.children,
                                    aliases: ["Install": "apply"])
    #expect(index.matches(" ").isEmpty)
    #expect(index.matches("apply").map(\.category) == ["General", "Other"])
    let results = index.matches("GENERAL   appLy")
    #expect(results.count == 1)
    #expect(results.first?.path == "General › System › Updates")
    #expect(results.first?.pane == "Updates")
}
