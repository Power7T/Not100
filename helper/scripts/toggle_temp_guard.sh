#!/bin/bash
set -u

GUARD_FILE="$HOME/.battery/.temp_guard_enabled"
PAUSE_FILE="$HOME/.battery/.temp_guard_paused"
SAVED_MAINTAIN_FILE="$HOME/.battery/.temp_guard_saved_maintain"
MAINTAIN_FILE="$HOME/.battery/maintain.percentage"
THRESHOLD_FILE="$HOME/.battery/.temp_guard_threshold"

THRESHOLD=35
if [ -f "$THRESHOLD_FILE" ]; then
    _T=$(cat "$THRESHOLD_FILE" 2>/dev/null | tr -d '[:space:]')
    if [[ "$_T" =~ ^[0-9]+$ ]] && [ "$_T" -ge 30 ] && [ "$_T" -le 45 ]; then
        THRESHOLD="$_T"
    fi
fi

if [ -f "$GUARD_FILE" ]; then
    rm -f "$GUARD_FILE"
    if [ -f "$PAUSE_FILE" ]; then
        MAINTAIN=$(cat "$SAVED_MAINTAIN_FILE" 2>/dev/null | tr -d '[:space:]')
        [ -z "$MAINTAIN" ] && MAINTAIN=$(cat "$MAINTAIN_FILE" 2>/dev/null | tr -d '[:space:]')
        rm -f "$PAUSE_FILE" "$SAVED_MAINTAIN_FILE"
        if [ -n "$MAINTAIN" ] && [ "$MAINTAIN" != "stop" ]; then
            /usr/local/bin/battery maintain "$MAINTAIN" >/dev/null 2>&1 || true
        else
            /usr/local/bin/battery charging on >/dev/null 2>&1 || true
        fi
    fi
    osascript -e 'display notification "Heat Guard DISABLED — charging will not be paused by temperature" with title "Not100 Heat Guard"' 2>/dev/null || true
else
    touch "$GUARD_FILE"
    osascript -e "display notification \"Heat Guard ENABLED — charging will pause if temp ≥ ${THRESHOLD}°C\" with title \"Not100 Heat Guard\"" 2>/dev/null || true
fi
exit 0
