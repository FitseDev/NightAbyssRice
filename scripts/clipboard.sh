#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

while true; do
    set +e
    result="$(
        cliphist list |
            rofi -dmenu -i -p "CLIPBOARD" \
                -theme "$BASE/rofi/picker.rasi" \
                -theme-str "$palette" \
                -kb-custom-1 "Control-Delete" \
                -kb-custom-2 "Alt-Delete"
    )"
    rc=$?
    set -e

    case "$rc" in
        0)
            [[ -n "$result" ]] || continue
            cliphist decode <<<"$result" | wl-copy
            exit 0
            ;;
        10)
            cliphist delete <<<"$result"
            ;;
        11)
            cliphist wipe
            exit 0
            ;;
        *)
            exit 0
            ;;
    esac
done
