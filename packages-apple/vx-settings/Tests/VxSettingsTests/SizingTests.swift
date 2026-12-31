#if os(macOS)
import Testing
import VxSettings

@Test func settingsSizingRespectsShortDisplays() {
    let size = SettingsWindowSize()
    #expect(size.minimumHeight(visibleHeight: nil) == 680)
    #expect(size.minimumHeight(visibleHeight: 900) == 680)
    #expect(size.minimumHeight(visibleHeight: 680) == 628)
    #expect(size.minimumHeight(visibleHeight: 48) == 0)
}
#endif
