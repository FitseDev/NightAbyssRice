#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
WALLDIR="$BASE/wallpapers"
CACHE="$BASE/state/thumbnails"
CURRENT="$BASE/state/current-wallpaper"

mkdir -p "$CACHE" "$BASE/state"

mapfile -d '' WALLS < <(
    find "$WALLDIR" -maxdepth 1 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' \
           -o -iname '*.png' -o -iname '*.webp' \) \
        -print0 | sort -z
)

((${#WALLS[@]})) || {
    echo "No wallpapers found in $WALLDIR" >&2
    exit 1
}

for i in "${!WALLS[@]}"; do
    source_image="${WALLS[$i]}"
    thumb="$CACHE/$i.png"

    if [[ ! -f "$thumb" || "$source_image" -nt "$thumb" ]]; then
        magick "$source_image" \
            -thumbnail '240x135^' \
            -gravity center -extent 240x135 \
            "$thumb"
    fi
done

selected="$(
    for i in "${!WALLS[@]}"; do
        printf '%s\0icon\x1f%s\n' \
            "$(basename "${WALLS[$i]}")" "$CACHE/$i.png"
    done |
    rofi -dmenu -i -show-icons -format s \
        -p "WALLPAPERS" \
        -theme "$BASE/rofi/wallpaper-picker.rasi" \
        -theme-str "$(cat "$BASE/rofi/palette.rasi" 2>/dev/null || true)"
)" || exit 0

IMAGE=""
for source_image in "${WALLS[@]}"; do
    if [[ "$(basename "$source_image")" == "$selected" ]]; then
        IMAGE="$source_image"
        break
    fi
done

[[ -n "$IMAGE" ]] || exit 1

"$BASE/scripts/apply-wallpaper.sh" "$IMAGE"
