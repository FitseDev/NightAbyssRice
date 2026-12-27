#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
STATE="$BASE/state"
STYLE="$BASE/waybar/style.css"

mkdir -p "$STATE"

stop_our_bars() {
    local pid
    for pid in $(pgrep -x waybar 2>/dev/null || true); do
        [[ -r "/proc/$pid/cmdline" ]] || continue
        local cmd
        cmd="$(tr '\0' ' ' < "/proc/$pid/cmdline")"
        if [[ "$cmd" == *"$BASE/waybar/"* ]]; then
            kill "$pid" 2>/dev/null || true
        fi
    done
    for _ in {1..20}; do
        pgrep -x waybar >/dev/null 2>&1 || break
        sleep 0.05
    done
    rm -f "$STATE/waybar-laptop.pid" "$STATE/waybar-external.pid"
}

start_bar() {
    local config="$1" pidfile="$2"
    setsid nohup waybar -c "$BASE/waybar/$config" -s "$STYLE" \
        >/dev/null 2>&1 &
    printf '%s\n' "$!" > "$STATE/$pidfile"
}

stop_our_bars
start_bar "config.jsonc" "waybar-laptop.pid"
if command -v hyprctl >/dev/null 2>&1 && hyprctl monitors -j 2>/dev/null | jq -e '.[] | select(.name == "DP-1")' >/dev/null 2>&1; then
    start_bar "config-external.jsonc" "waybar-external.pid"
fi
