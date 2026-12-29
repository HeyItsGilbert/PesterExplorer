# PesterExplorer

A terminal UI (TUI) for browsing a Pester test-run result interactively, rendered with Spectre.Console.

## Language

**List pane**:
The panel showing the navigable list of items (tests, blocks, files) at the current level of the result tree.

**Preview pane**:
The panel showing the detail/content of the currently selected item in the list pane.

**Viewport**:
The visible window of items from a list pane's full item list — only as many items as fit the pane's height are shown at once; the rest are scrolled.
_Avoid_: visible window, display window

**Scroll position**:
The index of the first item of a list pane's full item list that is currently shown at the top of its viewport.
_Avoid_: list offset, scroll offset
