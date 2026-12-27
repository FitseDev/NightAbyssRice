#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

dir="$HOME"

while true; do
    entries="$(
        {
            if [[ "$dir" != "$HOME" && "$dir" != "/" ]]; then
                printf '⬆  ..\n'
            fi
            find "$dir" -mindepth 1 -maxdepth 1 \
                -not -name '.*' -printf '%y\t%f\n' 2>/dev/null |
                sort -t $'\t' -k2,2 |
                awk -F'\t' '{ if ($1 == "d") print "󰉋  " $2 "/"; else print "󰈔  " $2 }'
        }
    )"

    choice="$(
        printf '%s\n' "$entries" |
            rofi -dmenu -i -p "$dir" \
                -theme "$BASE/rofi/picker.rasi" \
                -theme-str "$palette"
    )" || exit 0

    [[ -n "$choice" ]] || exit 0
    name="${choice#*  }"

    if [[ "$name" == "../" ]]; then
        dir="$(dirname "$dir")"
    elif [[ "$name" == */ ]]; then
        dir="$dir/${name%/}"
    elif [[ -e "$dir/$name" ]]; then
        xdg-open "$dir/$name" >/dev/null 2>&1 &
        exit 0
    fi
done
