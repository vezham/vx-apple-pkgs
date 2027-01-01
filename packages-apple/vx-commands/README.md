# VxCommands

Commands, search ranking and calculation. Add the VxCommands product from vx-apple-pkgs to the target that uses it.

Register CommandItem values using stable app-defined IDs. Registering an existing ID updates it in place. Pass the current query and a limit to CommandRegistry.suggestions. The host validates that an action is available and runs it.

A notes app could register New Note, Toggle Preview and Export Markdown. It can use CommandMatcher, Frecency and Calculator independently of the registry. Keep the host's search providers and recent-item storage separate.
