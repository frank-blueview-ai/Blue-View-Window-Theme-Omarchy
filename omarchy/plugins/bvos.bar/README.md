# Blue View taskbar

An Omarchy bar clone with a fixed padlock before the workspace section. Locked by default, it prevents widget drag-to-move, drag-to-remove, and dragging the entire bar to another edge. Normal clicks, scrolling, and panels still work. The padlock itself cannot be dragged away.

Click the padlock to toggle. State is stored in `bar.layoutLocked` in `~/.config/omarchy/shell.json`. Command-line and Settings layout edits remain available; this is protection against accidental pointer gestures, not an access-control boundary.

```bash
omarchy-shell bvos.bar-layout status
omarchy-shell bvos.bar-layout toggle
```

The installer activates `bvos.bar`, preserves the previous bar choice for uninstall, and restores the workspace widget if it is missing. Reinstalling preserves an explicit unlocked preference and the existing layout.

Version 1.1.0 uses the Omarchy 4.6 shell interfaces and lets you adjust the bar size for each monitor from its right-click menu. The installer and post-update hook select the matching bar implementation. Earlier Quattro shells use the version in `legacy/`.

The bar and its layout model derive from Omarchy and retain the MIT license in `LICENSE.omarchy`. The lock and sizing additions use the same license. The [standalone taskbar](https://github.com/frank-blueview-ai/omarchy-lockable-taskbar) uses the same plugin ID and has its own release history.
