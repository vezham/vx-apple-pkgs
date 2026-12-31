import Testing
import VxAbout

@Test func historyHandlesFirstHeadingSubsectionsAndMissingNotes() {
    let history = VxReleaseHistory(markdown: "## 2.0\r\n**New**\r\n### Details\r\nMore\r\n## 1.0\r\nOld\r\n## Empty")
    #expect(history.releases.map(\.title) == ["2.0", "1.0"])
    #expect(history.releases.first?.body == "**New**\n### Details\nMore")
    #expect(VxReleaseHistory(markdown: "# Intro").releases.isEmpty)
    #expect(VxReleaseHistory(resource: "missing-qa-file").releases.isEmpty)
}
