#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/NightHyprland"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

choice="$(
    rofi -dmenu -i -p "EMOJI" \
        -theme "$BASE/rofi/picker.rasi" \
        -theme-str "$palette" \
        < "$BASE/scripts/emoji-list.txt"
)" || exit 0

[[ -n "$choice" ]] || exit 0
awk '{print $1}' <<<"$choice" | head -n 1 | tr -d '\n' | wl-copy
