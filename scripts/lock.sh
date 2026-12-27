#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd -- "$SCRIPT_DIR/.." && pwd)"

if pidof hyprlock >/dev/null 2>&1; then
    exit 0
fi
cd "$BASE"
exec hyprlock -c "$BASE/hyprlock.conf"
