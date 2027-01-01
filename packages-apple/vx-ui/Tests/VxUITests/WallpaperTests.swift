#if os(macOS)
import SwiftUI
import Testing
import VxUI

@Test @MainActor func wallpaperPresetsRoundTrip() throws {
    for preset in WallpaperPreset.allCases {
        let (start, end, _) = preset.colors
        for hex in [start, end] {
            let color = try #require(WallpaperImage.color(hex: hex))
            #expect(WallpaperImage.hex(Color(nsColor: color)) == hex)
        }
    }
    #expect(WallpaperImage.color(hex: "nope") == nil)
}
#endif
