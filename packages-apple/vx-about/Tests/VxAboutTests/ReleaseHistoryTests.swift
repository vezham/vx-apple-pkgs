import Testing
import VxAbout

@Test func historyHandlesFirstHeadingSubsectionsAndMissingNotes() {
    let history = VxReleaseHistory(markdown: "## 2.0\r\n**New**\r\n### Details\r\nMore\r\n## 1.0\r\nOld\r\n## Empty")
    #expect(history.releases.map(\.title) == ["2.0", "1.0"])
    #expect(history.releases.first?.body == "**New**\n### Details\nMore")
    #expect(VxReleaseHistory(markdown: "# Intro").releases.isEmpty)
    #expect(VxReleaseHistory(resource: "missing-qa-file").releases.isEmpty)
}

import Foundation

@Test func updateNotesRespectFirstLaunchAndOptOut() throws {
    let name = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    func show(_ version: String) -> Bool {
        VxReleaseHistory.shouldPresentAfterUpdate(prefix: "sample", defaults: defaults, version: version)
    }
    #expect(!show("1"))
    #expect(!show("1"))
    #expect(show("2"))
    #expect(!show("2"))
    defaults.set(false, forKey: "sample.showAfterUpdates")
    #expect(!show("3"))
    defaults.set(true, forKey: "sample.showAfterUpdates")
    #expect(!show("3"))
    #expect(show("4"))
}
