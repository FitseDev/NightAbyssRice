#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

query="$(
    rofi -dmenu -i -p "WEB SEARCH" \
        -theme "$BASE/rofi/picker.rasi" \
        -theme-str "$palette"
)" || exit 0

[[ -n "$query" ]] || exit 0
encoded="$(printf '%s' "$query" | jq -sRr @uri)"
xdg-open "https://www.google.com/search?q=$encoded" >/dev/null 2>&1 &
