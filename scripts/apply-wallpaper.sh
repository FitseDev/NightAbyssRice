#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
WALLDIR="$BASE/wallpapers"
CURRENT="$BASE/state/current-wallpaper"
OLDPID="$BASE/state/swaybg.pid"

mkdir -p "$BASE/state" "$BASE/gtk" "$BASE/swayosd"

IMAGE="${1:-}"
if [[ -z "$IMAGE" ]]; then
    if [[ -s "$CURRENT" ]]; then
        IFS= read -r IMAGE < "$CURRENT" || true
    fi
fi

if [[ ! -f "$IMAGE" && -f "$BASE/.current_wallpaper" ]]; then
    IMAGE="$(readlink -f "$BASE/.current_wallpaper")"
fi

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

IMAGE="$(readlink -f "$IMAGE")"
printf '%s\n' "$IMAGE" > "$CURRENT"

# Stop the legacy swaybg process started by the old script, if any.
if [[ -s "$OLDPID" ]]; then
    read -r OLD_PID < "$OLDPID" || true
    if [[ "${OLD_PID:-}" =~ ^[0-9]+$ ]] && [[ -r "/proc/$OLD_PID/cmdline" ]]; then
        CMD="$(tr '\0' ' ' < "/proc/$OLD_PID/cmdline")"
        if [[ "$CMD" == *swaybg* && "$CMD" == *"$WALLDIR/"* ]]; then
            kill "$OLD_PID" 2>/dev/null || true
        fi
    fi
    rm -f "$OLDPID"
fi

applied=0
if command -v awww >/dev/null 2>&1; then
    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
        setsid awww-daemon >/dev/null 2>&1 &
        for _ in {1..40}; do
            awww query >/dev/null 2>&1 && break
            sleep 0.05
        done
    fi
    if awww img "$IMAGE" --resize crop \
        --transition-type grow --transition-duration 0.8 --transition-fps 60 \
        >/dev/null 2>&1; then
        applied=1
    fi
fi

if [[ "$applied" -eq 0 ]]; then
    if command -v swaybg >/dev/null 2>&1; then
        setsid swaybg -i "$IMAGE" -m fill >/dev/null 2>&1 &
        printf '%s\n' "$!" > "$BASE/state/swaybg.pid"
    fi
fi

# Regenerate every theme file from the wallpaper's palette.
if command -v wallust >/dev/null 2>&1; then
    (cd "$BASE" && wallust run -d "$BASE/wallust" -q -s "$IMAGE") >/dev/null 2>&1 || \
        echo "wallust failed for $IMAGE" >&2
fi

# Apply the generated accent to Hyprland's window borders live.
if [[ -f "$BASE/state/hypr-colors.sh" ]] && command -v hyprctl >/dev/null 2>&1; then
    # shellcheck source=/dev/null
    . "$BASE/state/hypr-colors.sh"
    hyprctl eval "hl.config({ general = { col = { active_border = { colors = { \"${ACTIVE_BORDER_COLOR_1}\", \"${ACTIVE_BORDER_COLOR_2}\" }, angle = ${ACTIVE_BORDER_ANGLE:-45} }, inactive_border = \"${INACTIVE_BORDER}\" } } })" >/dev/null 2>&1 || true
fi

# Reload live UI surfaces that cache their styles.
if pgrep -x waybar >/dev/null 2>&1 && [[ -x "$BASE/scripts/reload-waybar.sh" ]]; then
    "$BASE/scripts/reload-waybar.sh" >/dev/null 2>&1 || true
fi
if pgrep -x swaync >/dev/null 2>&1 && command -v swaync-client >/dev/null 2>&1; then
    swaync-client -rs >/dev/null 2>&1 || true
fi

# Restart SwayOSD so it picks up the regenerated stylesheet.
if [[ -s "$BASE/state/swayosd.pid" ]]; then
    read -r SWAYOSD_PID < "$BASE/state/swayosd.pid" || true
    if [[ "${SWAYOSD_PID:-}" =~ ^[0-9]+$ ]] && [[ -r "/proc/$SWAYOSD_PID/cmdline" ]]; then
        SWAYOSD_CMD="$(tr '\0' ' ' < "/proc/$SWAYOSD_PID/cmdline")"
        if [[ "$SWAYOSD_CMD" == *swayosd-server* ]]; then
            kill "$SWAYOSD_PID" 2>/dev/null || true
            for _ in {1..20}; do
                [[ -r "/proc/$SWAYOSD_PID/cmdline" ]] || break
                sleep 0.05
            done
        fi
    fi
    rm -f "$BASE/state/swayosd.pid"
fi
if command -v swayosd-server >/dev/null 2>&1; then
    "$BASE/scripts/start-swayosd.sh" >/dev/null 2>&1 || true
fi

echo "Wallpaper applied: $IMAGE"
