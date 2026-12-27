#!/usr/bin/env bash

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/night-battery-alerts"
STATE_FILE="$STATE_DIR/state"

mkdir -p "$STATE_DIR"

sent20=0
sent5=0

if [[ -r "$STATE_FILE" ]]; then
    read -r saved20 saved5 < "$STATE_FILE" || true
    [[ "${saved20:-}" == 1 ]] && sent20=1
    [[ "${saved5:-}" == 1 ]] && sent5=1
fi

# Allow Hyprland and SwayNC to start before the first check.
sleep 15

while true; do
    battery=""

    for candidate in /sys/class/power_supply/BAT*; do
        if [[ -r "$candidate/capacity" && -r "$candidate/status" ]]; then
            battery="$candidate"
            break
        fi
    done

    if [[ -z "$battery" ]]; then
        sleep 60
        continue
    fi

    capacity=$(< "$battery/capacity")
    status=$(< "$battery/status")

    if [[ ! "$capacity" =~ ^[0-9]+$ ]]; then
        sleep 60
        continue
    fi

    # Reset each alert only after charging above a recovery threshold.
    (( capacity > 25 )) && sent20=0
    (( capacity > 10 )) && sent5=0

    if [[ "$status" == "Discharging" ]]; then
        if (( capacity <= 5 )) && (( sent5 == 0 )); then
            notify-send \
                --app-name="NightAbyssRice Battery" \
                --urgency=critical \
                "CRITICAL: Battery ${capacity}%" \
                "Connect your charger now."
            sent5=1
            sent20=1

        elif (( capacity <= 20 )) && (( sent20 == 0 )); then
            notify-send \
                --app-name="NightAbyssRice Battery" \
                --urgency=normal \
                "Battery low: ${capacity}%" \
                "Battery is at 20% or below. Consider charging."
            sent20=1
        fi
    fi

    printf '%s %s\n' "$sent20" "$sent5" > "$STATE_FILE"
    sleep 30
done
