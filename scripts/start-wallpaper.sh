#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/NightHyprland"
WALLDIR="$BASE/wallpapers"
CURRENT="$BASE/state/current-wallpaper"
PIDFILE="$BASE/state/swaybg.pid"

mkdir -p "$BASE/state"

# Restore the last wallpaper selected by the wallpaper picker.
IMAGE=""
if [[ -s "$CURRENT" ]]; then
    IFS= read -r IMAGE < "$CURRENT" || true
fi

# Try the legacy wallpaper link if no saved selection exists.
if [[ ! -f "$IMAGE" && -f "$BASE/.current_wallpaper" ]]; then
    IMAGE="$(readlink -f "$BASE/.current_wallpaper")"
fi

# Choose the first available image only if no saved wallpaper exists.
if [[ ! -f "$IMAGE" ]]; then
    mapfile -t WALLS < <(
        find "$WALLDIR" -maxdepth 1 -type f \
            \( -iname '*.jpg' -o -iname '*.jpeg' \
               -o -iname '*.png' -o -iname '*.webp' \) |
        sort
    )
    IMAGE="${WALLS[0]:-}"
fi

if [[ -z "$IMAGE" || ! -f "$IMAGE" ]]; then
    echo "No valid wallpaper found in $WALLDIR" >&2
    exit 1
fi

# Stop only the previous swaybg process belonging to this wallpaper setup.
if [[ -s "$PIDFILE" ]]; then
    read -r OLD_PID < "$PIDFILE" || true
    if [[ "${OLD_PID:-}" =~ ^[0-9]+$ ]] &&
       [[ -r "/proc/$OLD_PID/cmdline" ]]; then
        CMD="$(tr '\0' ' ' < "/proc/$OLD_PID/cmdline")"
        if [[ "$CMD" == *swaybg* && "$CMD" == *"$WALLDIR/"* ]]; then
            kill "$OLD_PID" 2>/dev/null || true
        fi
    fi
fi

swaybg -i "$IMAGE" -m fill &
NEW_PID=$!

printf '%s\n' "$NEW_PID" > "$PIDFILE"
printf '%s\n' "$IMAGE" > "$CURRENT"

echo "NightHyprland wallpaper: $IMAGE"
