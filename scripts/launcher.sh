#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
exec rofi -show drun \
    -theme "$BASE/rofi/launcher.rasi" \
    -theme-str "$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
