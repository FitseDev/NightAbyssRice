#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/NightHyprland"
exec rofi -show drun \
    -theme "$BASE/rofi/launcher.rasi" \
    -theme-str "$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
