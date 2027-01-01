#if os(macOS)
import AppKit

/// Keep a stable order within the main window and auxiliary previews, dropping
/// the oldest tail first. The originating window remains eligible for cycling.
public enum WorkspaceRecentCycle {
    public static func items<Item: Identifiable>(main: [Item], previews: [Item],
                                                origin: Item?, selected: Item.ID?,
                                                limit: Int = 5, date: (Item) -> Date) -> [Item] {
        guard limit > 0 else { return [] }
        var primary = main[...]
        var auxiliary = previews.filter { $0.id != origin?.id }[...]
        let budget = limit - (origin == nil ? 0 : 1)
        while primary.count + auxiliary.count > budget {
            if let oldest = auxiliary.last,
               primary.last.map({ $0.id == selected || date(oldest) <= date($0) }) ?? true {
                auxiliary.removeLast()
            } else {
                primary.removeLast()
            }
        }
        if let origin { return [origin] + auxiliary + primary }
        return Array(primary + auxiliary)
    }

    public static func next(_ index: Int, delta: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let result = (index % count + delta % count) % count
        return result < 0 ? result + count : result
    }

    public enum Action { case finish, close, cancel, consume, forward }
    public static func action(for event: NSEvent, held: NSEvent.ModifierFlags, active: Bool) -> Action {
        if event.type == .flagsChanged, !event.modifierFlags.contains(held) { return .finish }
        guard event.type == .keyDown else { return .forward }
        if event.charactersIgnoringModifiers?.lowercased() == "w",
           event.modifierFlags.intersection([.control, .shift, .option, .command]) == .control, active {
            return event.isARepeat ? .consume : .close
        }
        return event.keyCode == 53 ? .cancel : .forward
    }
}
#endif
