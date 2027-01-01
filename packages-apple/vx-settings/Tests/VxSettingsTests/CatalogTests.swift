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
