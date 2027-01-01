import Testing
@testable import VxUI

@MainActor
struct IconTests {
    @Test func iconValuesRoundTrip() {
        for raw in ["👩🏽‍💻", "emoji:👩🏽‍💻"] {
            #expect(VxIcon(raw).pickerValue == "emoji:👩🏽‍💻")
            #expect(VxIcon(raw).value == "emoji:👩🏽‍💻")
        }
        #expect(VxIcon("doc.fill").pickerValue == "symbol:doc.fill")
        #expect(VxIcon("symbol:doc.fill").value == "doc.fill")
    }

    @Test func searchCatalogAndSymbols() {
        let emoji = VxIconPicker.matches(term: "rocket", symbols: nil, category: 0)
        #expect(emoji.contains { $0.value == "emoji:🚀" })
        let typed = VxIconPicker.matches(term: "👩🏽‍💻", symbols: nil, category: 0)
        #expect(typed.first?.value == "emoji:👩🏽‍💻")
        let symbols = VxIconPicker.matches(term: "Doc Fill", symbols: ["doc.fill", "book"], category: 0)
        #expect(symbols.map(\.value) == ["symbol:doc.fill"])
    }
}
