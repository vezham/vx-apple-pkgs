import Foundation
import Testing
import VxUI

@Test func gradientDecodesPreviousFormat() throws {
    let encoded = Data(##"{"colours":["#abcdef","invalid","#011122"]}"##.utf8)
    let gradient = try JSONDecoder().decode(VxGradient.self, from: encoded)
    #expect(gradient.colours == ["#abcdef", "#011122"])
    #expect(gradient.angle == 135 && !gradient.grain)
    #expect(try JSONDecoder().decode(VxGradient.self, from: JSONEncoder().encode(gradient)) == gradient)
    #expect(VxGradient(colours: gradient.colours, angle: .infinity, grain: true) == nil)
    #expect(VxGradient(colours: ["#abcdef"], angle: 0, grain: false) == nil)
}

@Test func instantOverridesMotionPreferences() {
    let instant = VxMotion(reduceMotion: false, instant: true)
    #expect(instant.reduced && instant.dockDuration == 0)
    #expect(VxMotion(reduceMotion: false).dockDuration == 0.3)
    #expect(VxMotion(reduceMotion: true).dockDuration < 0.3)
}
