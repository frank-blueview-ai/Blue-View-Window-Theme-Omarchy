#!/bin/bash
# Blue View OS desktop for Omarchy: glass title bars, the Blue View OS theme,
# and the above-the-clouds screensaver.
#
# Copyright (c) 2026 The Blue View Group Corporation. Author: Frank Perez <frank@blueview.ai>
# Licensed under the PolyForm Noncommercial License 1.0.0. See LICENSE.
#
# Usage: ./install.sh [--no-theme]

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLY_THEME=1
[[ ${1:-} == "--no-theme" ]] && APPLY_THEME=0

step() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
backup() { [[ -e $1 ]] && cp "$1" "$1.bak.$(date +%s)"; return 0; }

command -v omarchy >/dev/null || { echo "Blue View OS desktop needs Omarchy (https://omarchy.org)." >&2; exit 1; }
for tool in jq curl git make g++ pkg-config hyprctl python3; do
  command -v "$tool" >/dev/null || { echo "Missing required tool: $tool" >&2; exit 1; }
done
[[ -f /usr/include/hyprland/src/version.h ]] || { echo "Hyprland headers not found in /usr/include/hyprland." >&2; exit 1; }

step "Installing commands"
install -Dm755 "$SRC/bin/bvos-window-minimize" "$HOME/.local/bin/bvos-window-minimize"
install -Dm755 "$SRC/bin/bvos-window-opacity" "$HOME/.local/bin/bvos-window-opacity"
install -Dm755 "$SRC/bin/bvos-hyprbars-build" "$HOME/.local/bin/bvos-hyprbars-build"
install -Dm755 "$SRC/bin/bvos-snap-build" "$HOME/.local/bin/bvos-snap-build"

step "Building the title-bar plugin (hyprbars + Blue View OS button alignment)"
install -Dm644 "$SRC/hyprbars/hyprbars-bvos.patch" "$HOME/.local/share/bvos/hyprbars-bvos.patch"
install -Dm644 "$SRC/hyprbars/hyprbars-bvos-0.57.2.patch" "$HOME/.local/share/bvos/hyprbars-bvos-0.57.2.patch"
"$HOME/.local/bin/bvos-hyprbars-build" --force

step "Building the window-snapping plugin"
install -Dm644 "$SRC/snap/main.cpp" "$HOME/.local/share/bvos/snap/main.cpp"
install -Dm644 "$SRC/snap/Makefile" "$HOME/.local/share/bvos/snap/Makefile"
install -Dm644 "$SRC/snap/hyprland-0.56.patch" "$HOME/.local/share/bvos/snap/hyprland-0.56.patch"
"$HOME/.local/bin/bvos-snap-build" --force

step "Configuring Hyprland window chrome"
install -Dm644 "$SRC/hypr/bvos-titlebars.lua" "$HOME/.config/hypr/bvos-titlebars.lua"
install -Dm644 "$SRC/hypr/bvos-windows.lua" "$HOME/.config/hypr/bvos-windows.lua"
hypr_config="$HOME/.config/hypr/hyprland.lua"
if ! grep -Fxq 'require("hypr.bvos-titlebars")' "$hypr_config" ||
   ! grep -Fq 'require("hypr.bvos-windows")' "$hypr_config" ||
   ! grep -Fq 'require("hypr.bvos-settings")' "$hypr_config"; then
  backup "$hypr_config"
fi
if ! grep -Fxq 'require("hypr.bvos-titlebars")' "$hypr_config"; then
  # The workspace modes can load title bars while the saved layouts are read.
  # Install the override before either entry point into that code.
  workspace_config="^[[:space:]]*require[[:space:]]*\\(?[[:space:]]*[\"']default\\.hypr\\.(toggles|workspace-layouts|workspace-modes)[\"']"
  if grep -Eq "$workspace_config" "$hypr_config"; then
    sed -Ei "0,/$workspace_config/{ //i require(\"hypr.bvos-titlebars\")
}" "$hypr_config"
  else
    printf '\nrequire("hypr.bvos-titlebars")\n' >>"$hypr_config"
  fi
fi
if ! grep -Fq 'require("hypr.bvos-windows")' "$hypr_config"; then
  printf '\n-- Blue View OS glass title bars and window buttons.\nrequire("hypr.bvos-windows")\n' >>"$hypr_config"
fi

step "Installing Blue View window and bar settings"
# FileView watches these paths for changes. Create only missing files so a
# fresh install sees the first preference update without a shell restart.
mkdir -p "$HOME/.local/state/bvos" "$HOME/.config/omarchy"
if [[ ! -e $HOME/.local/state/bvos/display.json ]]; then
  printf '{}\n' >"$HOME/.local/state/bvos/display.json"
fi
if [[ ! -e $HOME/.config/omarchy/shell.toml ]]; then
  : >"$HOME/.config/omarchy/shell.toml"
fi
install -Dm644 "$SRC/hypr/bvos-settings.lua" "$HOME/.config/hypr/bvos-settings.lua"
for name in bvos-appearance bvos-opacity-apps bvos-bar-glass; do
  if [[ ! -e $HOME/.config/hypr/$name.lua ]]; then
    printf '%s\n' "-- Blue View user settings." >"$HOME/.config/hypr/$name.lua"
  fi
done
if ! grep -Fq 'require("hypr.bvos-settings")' "$hypr_config"; then
  printf '\n-- Blue View settings and appearance.\nrequire("hypr.bvos-settings")\n' >>"$hypr_config"
fi
panel="$HOME/.config/omarchy/bar/modules/bvos-desktop.qml"
if ! cmp -s "$SRC/omarchy/bar/modules/bvos-desktop.qml" "$panel"; then
  backup "$panel"
fi
install -Dm644 "$SRC/omarchy/bar/modules/bvos-desktop.qml" "$panel"
install -Dm644 "$SRC/omarchy/bar/assets/blueview-ovals.svg" "$HOME/.config/omarchy/bar/assets/blueview-ovals.svg"
install -Dm644 "$SRC/omarchy/bar/assets/blueview-glass-polished.svg" "$HOME/.config/omarchy/bar/assets/blueview-glass-polished.svg"
mkdir -p "$HOME/.config/omarchy/plugins/bvos.window-opacity"
cp -r "$SRC/omarchy/plugins/bvos.window-opacity/." "$HOME/.config/omarchy/plugins/bvos.window-opacity/"

step "Installing the update hooks (rebuild the plugins after Hyprland updates)"
install -Dm755 "$SRC/hooks/post-update.d/bvos-hyprbars" "$HOME/.config/omarchy/hooks/post-update.d/bvos-hyprbars"
install -Dm755 "$SRC/hooks/post-update.d/bvos-snap" "$HOME/.config/omarchy/hooks/post-update.d/bvos-snap"

step "Installing brand fonts (Geist, Manrope, Inter)"
fonts="$HOME/.local/share/fonts/bvos"
mkdir -p "$fonts"
declare -A FONT_URLS=(
  [Geist-Variable.ttf]="https://github.com/google/fonts/raw/main/ofl/geist/Geist%5Bwght%5D.ttf"
  [Manrope-Variable.ttf]="https://github.com/google/fonts/raw/main/ofl/manrope/Manrope%5Bwght%5D.ttf"
  [Inter-Variable.ttf]="https://github.com/google/fonts/raw/main/ofl/inter/Inter%5Bopsz,wght%5D.ttf"
)
for name in "${!FONT_URLS[@]}"; do
  [[ -s $fonts/$name ]] || curl -fsSL "${FONT_URLS[$name]}" -o "$fonts/$name" || echo "Could not download $name (the screensaver falls back to system fonts)."
done
fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true

step "Installing the screensaver plugin"
plugin="$HOME/.config/omarchy/plugins/bvos.screensaver"
mkdir -p "$plugin"
cp -r "$SRC/omarchy/plugins/bvos.screensaver/." "$plugin/"
chmod +x "$plugin/weather.sh" "$plugin/satellites.sh"
rm -f "$plugin/clouds.frag"   # replaced by sky.glsl in newer versions
if [[ -x /usr/lib/qt6/bin/qsb ]]; then
  /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -DSKY_PASS -o "$plugin/sky.frag.qsb" "$plugin/sky.glsl"
  /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -DCLOUD_PASS -o "$plugin/clouds.frag.qsb" "$plugin/sky.glsl"
fi

step "Installing the lockable taskbar"
mkdir -p "$HOME/.config/omarchy/plugins/bvos.bar"
cp -r "$SRC/omarchy/plugins/bvos.bar/." "$HOME/.config/omarchy/plugins/bvos.bar/"
install -Dm755 "$SRC/hooks/post-update.d/bvos-taskbar" "$HOME/.config/omarchy/hooks/post-update.d/bvos-taskbar"
"$HOME/.config/omarchy/hooks/post-update.d/bvos-taskbar"

# Prefer an installed user clone when restoring missing workspace numbers.
workspace_id="omarchy.workspaces"
for manifest in "$HOME/.config/omarchy/plugins/"*/manifest.json; do
  [[ -f $manifest ]] || continue
  candidate=$(jq -r 'if .omarchy.clonedFrom == "omarchy.workspaces" then .id else empty end' "$manifest")
  if [[ -n $candidate ]]; then
    workspace_id="$candidate"
    break
  fi
done

shell_json="$HOME/.config/omarchy/shell.json"
if [[ -f $shell_json ]]; then
  backup "$shell_json"
  tmp=$(mktemp "${shell_json}.XXXXXX")
  jq --arg workspace "$workspace_id" '
    .plugins = ((.plugins // []) | if any(.[]; .id == "bvos.screensaver") then . else . + [{"id":"bvos.screensaver"}] end | if any(.[]; .id == "bvos.window-opacity") then . else . + [{"id":"bvos.window-opacity"}] end)
    | if .bar.id != "bvos.bar" then .bar.blueViewPreviousBar = (.bar.id // "omarchy.bar") else . end
    | .bar.id = "bvos.bar"
    | if (.bar | has("layoutLocked")) then . else .bar.layoutLocked = true end
    | if any((.bar.layout // {})[][]; (.id == $workspace or .id == "omarchy.workspaces" or ((.id // "") | endswith(".workspaces")))) then .
      else .bar.layout.left = ((.bar.layout.left // []) + [{"id": $workspace}])
      end
    | .disabledPlugins = ((.disabledPlugins // []) | map(select(. != "bvos.bar" and . != $workspace)))
    | .bar.layout.right = ((.bar.layout.right // []) | if any(.[]; .id == "bvos-desktop") then . else . + [{"id":"bvos-desktop", "type":"qml"}] end)
  ' "$shell_json" >"$tmp"
  chmod --reference="$shell_json" "$tmp"
  mv -f "$tmp" "$shell_json"
fi

# The Blue View OS screensaver replaces Omarchy's terminal screensaver.
omarchy-toggle screensaver-off on

step "Installing the Blue View OS theme"
mkdir -p "$HOME/.config/omarchy/themes/blue-view-os"
cp -r "$SRC/omarchy/themes/blue-view-os/." "$HOME/.config/omarchy/themes/blue-view-os/"
(( APPLY_THEME )) && omarchy theme set blue-view-os

step "Loading everything"
# Release any previously mapped binaries before reloading the two paths
# declared in bvos-windows.lua, including after reinstalling at the same path.
for plugin in /usr/lib/omarchy-hyprland-titlebars/titlebars.so "$HOME/.local/lib/bvos/hyprbars.so" "$HOME/.local/lib/bvos/bvos-snap.so"; do
  hyprctl plugin unload "$plugin" >/dev/null 2>&1 || true
done
hyprctl reload >/dev/null
omarchy restart shell >/dev/null 2>&1 || true

errors=$(hyprctl configerrors)
if [[ -n ${errors// /} ]]; then
  echo "Hyprland reported config errors:" >&2
  echo "$errors" >&2
  exit 1
fi

if ! hyprctl -j plugin list | jq -e 'map(.name) | (index("hyprbars") != null and index("bvos-snap") != null)' >/dev/null; then
  echo "Hyprland did not load both Blue View window plugins. Check hyprctl plugin list." >&2
  exit 1
fi

cat <<'DONE'

Blue View OS desktop is installed.

  Window buttons   left: minimize, maximize, float, opacity   right: close
  Settings         click the Blue View icon in the bar
  Taskbar lock     click the padlock at the start of the bar to unlock/relock
  Minimized tray   SUPER + M
  Snap windows     drag to an edge (half), the top (maximize) or a corner (quarter)
  Screensaver      starts after idle.screensaver seconds (~/.config/omarchy/shell.json)
  Background       Blue View settings → Desktop background
  Preview it       omarchy-shell bvos-screensaver preview live now
DONE
