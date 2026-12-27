#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

rofi -dmenu -i -p "KEYBINDS  ·  Enter to close" \
    -theme "$BASE/rofi/picker.rasi" \
    -theme-str "$palette" \
    < "$BASE/scripts/keybinds.txt" >/dev/null || true
