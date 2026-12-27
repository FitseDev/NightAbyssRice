#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
    raise)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --brightness raise
        fi
        exec brightnessctl -e4 -n2 set 5%+
        ;;
    lower)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --brightness lower
        fi
        exec brightnessctl -e4 -n2 set 5%-
        ;;
esac
