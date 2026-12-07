#!/bin/bash
# Remove the Blue View OS desktop from Omarchy.
#
# Copyright (c) 2026 The Blue View Group Corporation. Author: Frank Perez <frank@blueview.ai>
# Licensed under the PolyForm Noncommercial License 1.0.0. See LICENSE.

set -uo pipefail

sed -i '/^require("hypr.bvos-titlebars")$/d; /-- Blue View OS glass title bars and window buttons./d; /require("hypr.bvos-windows")/d; /-- Blue View settings and appearance./d; /require("hypr.bvos-settings")/d' "$HOME/.config/hypr/hyprland.lua"
hyprctl plugin unload "$HOME/.local/lib/bvos/hyprbars.so" >/dev/null 2>&1
hyprctl plugin unload "$HOME/.local/lib/bvos/bvos-snap.so" >/dev/null 2>&1

rm -f "$HOME/.config/hypr/bvos-windows.lua" \
  "$HOME/.config/hypr/bvos-titlebars.lua" \
  "$HOME/.config/hypr/bvos-settings.lua" \
  "$HOME/.local/bin/bvos-window-opacity" \
  "$HOME/.config/omarchy/bar/modules/bvos-desktop.qml" \
  "$HOME/.config/omarchy/bar/assets/blueview-ovals.svg" \
  "$HOME/.config/omarchy/bar/assets/blueview-glass-polished.svg" \
  "$HOME/.local/bin/bvos-window-minimize" \
  "$HOME/.local/bin/bvos-hyprbars-build" \
  "$HOME/.local/bin/bvos-snap-build" \
  "$HOME/.config/omarchy/hooks/post-update.d/bvos-taskbar" \
  "$HOME/.config/omarchy/hooks/post-update.d/bvos-hyprbars" \
  "$HOME/.config/omarchy/hooks/post-update.d/bvos-snap"
rm -rf "$HOME/.local/lib/bvos" "$HOME/.local/share/bvos" "$HOME/.config/omarchy/plugins/bvos.screensaver" "$HOME/.config/omarchy/plugins/bvos.window-opacity" "$HOME/.config/omarchy/plugins/bvos.bar"

shell_json="$HOME/.config/omarchy/shell.json"
if [[ -f $shell_json ]]; then
  tmp=$(mktemp)
  jq 'if .bar.id == "bvos.bar" then .bar.id = (.bar.blueViewPreviousBar // "omarchy.bar") else . end
    | del(.bar.blueViewPreviousBar)
    | .plugins = ((.plugins // []) | map(select(.id != "bvos.screensaver" and .id != "bvos.window-opacity"))) | .bar.layout.right = ((.bar.layout.right // []) | map(select(.id != "bvos-desktop")))' "$shell_json" >"$tmp" && cat "$tmp" >"$shell_json"
  rm -f "$tmp"
fi

# Bring back Omarchy's terminal screensaver.
omarchy-toggle screensaver-off off

hyprctl reload >/dev/null
omarchy restart shell >/dev/null 2>&1

echo "Blue View OS desktop removed. The theme stays in ~/.config/omarchy/themes/blue-view-os;"
echo "switch themes with: omarchy theme set <name>"
