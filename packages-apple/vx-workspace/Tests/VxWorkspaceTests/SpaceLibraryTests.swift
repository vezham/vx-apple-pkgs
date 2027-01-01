import Foundation
import Testing
@testable import VxWorkspace

private struct SectionValue: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
}

private struct SheetValue: Identifiable, Codable, Equatable {
    var id = UUID()
    var group: UUID
}

private struct Sheets: WorkspaceContent {
    var groups = [SectionValue(name: "Default")]
    var documents: [SheetValue] = []
    mutating func repairReferences() {
        for index in documents.indices where !groups.map(\.id).contains(documents[index].group) {
            documents[index].group = groups[0].id
        }
    }
}

@Test func synchronizedDocumentsKeepLocalSelectionAndSplit() throws {
    let personal = WorkspaceSpace(name: "Personal")
    let work = WorkspaceSpace(name: "Work", icon: "📌", color: 2)
    var local = WorkspaceLibrary(space: personal, content: Sheets())
    let pair = [SheetValue(group: local.value.groups[0].id), SheetValue(group: local.value.groups[0].id)]
    local.value.documents = pair
    local.split = .divided(.stacked, 0.45, .pane(pair[0].id), .pane(pair[1].id))
    local.focusedPane = pair[1].id
    var remote = local
    remote.add(work, content: Sheets())
    remote.move([1], to: 0)
    try local.apply(records: remote.records())
    #expect(local.spaces == [work, personal])
    #expect(local.selected == personal.id)
    #expect(local.split?.tabs == pair.map(\.id))
    #expect(local.focusedPane == pair[1].id)
    #expect(try local.records() == remote.records())
    local.select(work.id)
    #expect(local.split == nil)
    #expect(local.focusedPane == nil)
    local.remove(work.id)
    #expect(local.selected == personal.id)
    #expect(local.split?.tabs == pair.map(\.id))
}

@Test func recordsValidateBeforeChangingTheLibrary() throws {
    var library = WorkspaceLibrary(space: WorkspaceSpace(name: "One"), content: Sheets())
    let original = try library.records()
    let collection = try #require(original.keys.first { $0.hasPrefix("group/") })
    var invalid = original
    invalid.removeValue(forKey: collection)
    #expect(throws: (any Error).self) { try library.apply(records: invalid) }
    #expect(try library.records() == original)
    invalid[collection] = String(decoding: try JSONEncoder().encode(SectionValue()), as: UTF8.self)
    #expect(throws: (any Error).self) { try library.apply(records: invalid) }
    #expect(try library.records() == original)
    library.value.documents.append(SheetValue(group: UUID()))
    try library.apply(records: library.records())
    #expect(library.value.documents.first?.group == library.value.groups[0].id)
}


#if os(macOS)
@Test @MainActor func numberedCommandsRespectActualTargets() {
    var hits: [Int] = []
    let two = WorkspaceNumberedSelection(["Today", "All"]) { hits.append($0) }
    two.activate(-1)
    two.activate(1)
    two.activate(2)
    #expect(hits == [1])
    let many = WorkspaceNumberedSelection((0...24).map(String.init)) { hits.append($0) }
    #expect(many.titles.count == 9)
    many.activate(9)
    many.activate(8)
    #expect(hits == [1, 8])
}
#endif

@Test func emptySpaceCopiesCannotBeTransferred() {
    let copy = WorkspaceSpaceCopy(space: WorkspaceSpace(name: "Empty"), content: [String](), itemCount: 0)
    #expect(throws: CocoaError.self) { try copy.encoded() }
}
