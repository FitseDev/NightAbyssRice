#!/usr/bin/env bash
set -euo pipefail

tmp="$(mktemp /tmp/night-shot-XXXXXX.png)"
trap 'rm -f "$tmp"' EXIT

if command -v slurp >/dev/null 2>&1; then
    geometry="$(slurp)" || exit 0
    grim -g "$geometry" "$tmp"
else
    grim "$tmp"
fi

swappy -f "$tmp" >/dev/null 2>&1 || true
