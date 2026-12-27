#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
palette="$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
[[ -n "$palette" ]] || palette="* {}"

mapfile -t addresses < <(
    hyprctl clients -j |
        jq -r '.[] | select(.mapped != false) | .address'
)
((${#addresses[@]})) || exit 0

choice="$(
    hyprctl clients -j |
        jq -r '.[] | select(.mapped != false) |
            [.workspace.name, (.class // "?"), (.title // "")] | @tsv' |
        awk -F'\t' '{
            printf "%02d  [%s] %s — %s\n", NR, $1, $2, $3
        }' |
        rofi -dmenu -i -p "WINDOWS" \
            -theme "$BASE/rofi/picker.rasi" \
            -theme-str "$palette"
)" || exit 0

idx="${choice%% *}"
[[ "$idx" =~ ^[0-9]+$ ]] || exit 0
addr="${addresses[$((10#$idx - 1))]:-}"
[[ -n "$addr" ]] || exit 0
hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
