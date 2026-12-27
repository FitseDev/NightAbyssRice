#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
    raise)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --output-volume raise
        fi
        exec wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
        ;;
    lower)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --output-volume lower
        fi
        exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
        ;;
    mute)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --output-volume mute-toggle
        fi
        exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
        ;;
    mic-mute)
        if command -v swayosd-client >/dev/null 2>&1; then
            exec swayosd-client --input-volume mute-toggle
        fi
        exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
        ;;
esac
