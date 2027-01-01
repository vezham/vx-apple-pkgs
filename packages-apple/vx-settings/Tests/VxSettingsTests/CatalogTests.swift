import SwiftUI
import Testing
import VxSettings

@Test func nestedSettingsRestoreAndScope() {
    let updates = SettingsPane(id: "updates", title: "Software Update", symbol: "gear", color: .gray,
                               items: ["Automatic updates"])
    let general = SettingsPane(id: "general", title: "General", symbol: "gear", color: .blue, children: [updates])
    let catalog = SettingsCatalog([[general]], aliases: ["Automatic updates": "sparkle"])
    #expect(catalog.navigation(restoring: "removed", fallback: "general").page.pane == "general")
    var nav = catalog.navigation(restoring: "updates", fallback: "general")
    #expect(nav.page.pane == "updates")
    nav.back()
    #expect(nav.page.pane == "general")
    nav.forward()
    #expect(nav.page.pane == "updates")
    #expect(catalog.index.matches("sparkle").map(\.category) == ["general"])
    #expect(catalog.category(for: "updates") == "general")
    nav.search("sparkle")
    nav.filter("general")
    nav.showResult(in: "updates", target: "Automatic updates")
    #expect(nav.page.target == "Automatic updates")
    nav.back()
    #expect(nav.page.scope == "general")
    #expect(nav.page.showingResults)
}

@Test func workspaceCapabilitiesFilterSearchAndMenus() {
    let canvas = WorkspaceSettings(tabs: false, splitPanes: false, customizableTabs: true)
    let simple = WorkspaceSettings.catalog([[canvas.interface(), canvas.spaces()]])
    #expect(simple.index.matches("divider").isEmpty)
    #expect(simple.index.matches("pane").isEmpty)
    #expect(simple.index.matches("tabs").isEmpty)
    #expect(simple.index.matches("sidebar position").first?.title == "Sidebar position")
    #expect(!canvas.numberedItems)
    let browser = WorkspaceSettings(customizableTabs: true)
    let full = WorkspaceSettings.catalog([[browser.interface(extra: ["Bookmarks"]), browser.spaces()]],
                                         aliases: ["Tab layout": "orientation"])
    #expect(full.index.matches("customize tabs").first?.pane == "interface")
    #expect(full.index.matches("orientation top").first?.title == "Tab layout")
    #expect(full.index.matches("divider").first?.title == "Show divider handles")
    #expect(full.index.matches("Bookmarks").count == 1)
    #expect(full.index.matches("Control-1").first?.pane == "spaces")
}
