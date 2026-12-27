#!/usr/bin/env bash
set -euo pipefail

if rfkill list wifi bluetooth 2>/dev/null | grep -q 'Soft blocked: no'; then
    rfkill block wifi bluetooth
    notify-send "Airplane mode" "Wireless and Bluetooth blocked"
else
    rfkill unblock wifi bluetooth
    notify-send "Airplane mode" "Wireless and Bluetooth enabled"
fi
