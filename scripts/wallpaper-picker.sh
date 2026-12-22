#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/NightHyprland"
WALLDIR="$BASE/wallpapers"
CACHE="$BASE/state/thumbnails"
CURRENT="$BASE/state/current-wallpaper"
PIDFILE="$BASE/state/swaybg.pid"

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

# Create small, reusable thumbnails only when needed.
for i in "${!WALLS[@]}"; do
    source_image="${WALLS[$i]}"    thumb="$CACHE/$i.png"

    if [[ ! -f "$thumb" || "$source_image" -nt "$thumb" ]]; then
        magick "$source_image" \
            -thumbnail '240x135^' \
            -gravity center -extent 240x135 \
            "$thumb"
    fi
done

# Send filenames and thumbnail icons to Rofi.
selected="$(
    for i in "${!WALLS[@]}"; do
        printf '%s\0icon\x1f%s\n' \
            "$(basename "${WALLS[$i]}")" "$CACHE/$i.png"
    done |
    rofi -dmenu -i -show-icons -format s \
        -p "NIGHT / WALLPAPERS" \
        -theme "$BASE/rofi/wallpaper-picker.rasi"
)" || exit 0

# Resolve the chosen filename to its original image.
IMAGE=""
for source_image in "${WALLS[@]}"; do
    if [[ "$(basename "$source_image")" == "$selected" ]]; then
        IMAGE="$source_image"
        break
    fi
done

[[ -n "$IMAGE" ]] || exit 1

# Stop only the wallpaper process previously recorded by this setup.
if [[ -f "$PIDFILE" ]]; then
    read -r OLD_PID < "$PIDFILE" || true
    if [[ "${OLD_PID:-}" =~ ^[0-9]+$ ]] &&
       [[ -r "/proc/$OLD_PID/cmdline" ]] &&
       tr '\0' ' ' < "/proc/$OLD_PID/cmdline" |
           grep -Fq "$WALLDIR/"; then
        kill "$OLD_PID" 2>/dev/null || true
    fi
fi

swaybg -i "$IMAGE" -m fill &
NEW_PID=$!

printf '%s\n' "$NEW_PID" > "$PIDFILE"
printf '%s\n' "$IMAGE" > "$CURRENT"
printf 'Applied wallpaper: %s\n' "$(basename "$IMAGE")"
