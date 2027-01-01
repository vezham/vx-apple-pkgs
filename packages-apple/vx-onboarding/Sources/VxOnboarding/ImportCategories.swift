public enum ImportCategories {
    /// Selecting a dependent item selects its container. Clearing that container clears its dependants.
    public static func toggle<Item: Hashable>(_ item: Item, in selection: inout Set<Item>,
                                              parent: Item, children: Set<Item>) {
        if selection.remove(item) != nil {
            if item == parent { selection.subtract(children) }
        } else {
            selection.insert(item)
            if children.contains(item) { selection.insert(parent) }
        }
    }
}
