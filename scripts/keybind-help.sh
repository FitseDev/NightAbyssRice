#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/NightHyprland"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

rofi -dmenu -i -p "KEYBINDS  ·  Enter to close" \
    -theme "$BASE/rofi/picker.rasi" \
    -theme-str "$palette" \
    < "$BASE/scripts/keybinds.txt" >/dev/null || true
