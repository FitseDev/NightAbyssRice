#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"
PIDFILE="$BASE/state/swayosd.pid"
mkdir -p "$BASE/state"

command -v swayosd-server >/dev/null 2>&1 || exit 0

if [[ -s "$PIDFILE" ]]; then
    read -r OLD_PID < "$PIDFILE" || true
    if [[ "${OLD_PID:-}" =~ ^[0-9]+$ ]] && [[ -r "/proc/$OLD_PID/cmdline" ]]; then
        CMD="$(tr '\0' ' ' < "/proc/$OLD_PID/cmdline")"
        if [[ "$CMD" == *swayosd-server* ]]; then
            exit 0
        fi
    fi
    rm -f "$PIDFILE"
fi

EXISTING="$(pgrep -x swayosd-server 2>/dev/null | head -n 1 || true)"
if [[ -n "$EXISTING" ]]; then
    printf '%s\n' "$EXISTING" > "$PIDFILE"
    exit 0
fi

setsid nohup swayosd-server >/dev/null 2>&1 &
printf '%s\n' "$!" > "$PIDFILE"
