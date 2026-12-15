#!/bin/bash
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

ACTION="${1:-}"
TARGET="${2:-}"
LOG="$HOME/.battery/battery.log"
CHARGE_PID_FILE="$HOME/.battery/charge.pid"

if [ "$ACTION" = "stop" ]; then
    if [ -f "$CHARGE_PID_FILE" ]; then
        OLD_PID=$(cat "$CHARGE_PID_FILE" 2>/dev/null | tr -d '[:space:]')
        [ -n "$OLD_PID" ] && kill "$OLD_PID" >/dev/null 2>&1 || true
    fi
    pkill -f "/usr/local/bin/battery (charge|discharge)" >/dev/null 2>&1 || true
    /usr/local/bin/battery adapter off >/dev/null 2>&1 || true
    rm -f "$CHARGE_PID_FILE"
    osascript -e 'display notification "One-time charge/discharge stopped." with title "Not100"' 2>/dev/null || true
    exit 0
fi

if [ "$ACTION" != "charge" ] && [ "$ACTION" != "discharge" ]; then
    exit 1
fi
if ! [[ "$TARGET" =~ ^[0-9]+$ ]] || [ "$TARGET" -lt 1 ] || [ "$TARGET" -gt 100 ]; then
    exit 1
fi

# Stop any prior one-time charge/discharge
if [ -f "$CHARGE_PID_FILE" ]; then
    OLD_PID=$(cat "$CHARGE_PID_FILE" 2>/dev/null | tr -d '[:space:]')
    [ -n "$OLD_PID" ] && kill "$OLD_PID" >/dev/null 2>&1 || true
    rm -f "$CHARGE_PID_FILE"
fi

if [ "$ACTION" = "charge" ]; then
    osascript -e "display notification \"Charging to ${TARGET}% started (maintain paused).\" with title \"Not100\"" 2>/dev/null || true
    nohup bash -c "
        /usr/local/bin/battery charge \"$TARGET\" >> \"$LOG\" 2>&1
        osascript -e 'display notification \"Reached ${TARGET}% (maintain is paused — re-select target when ready).\" with title \"Not100 Charge Complete\"' 2>/dev/null || true
    " >/dev/null 2>&1 &
else
    osascript -e "display notification \"Discharging to ${TARGET}% started (maintain paused).\" with title \"Not100\"" 2>/dev/null || true
    nohup bash -c "
        echo \$\$ > \"$CHARGE_PID_FILE\"
        trap 'rm -f \"$CHARGE_PID_FILE\"' EXIT INT TERM
        /usr/local/bin/battery maintain stop >> \"$LOG\" 2>&1
        /usr/local/bin/battery discharge \"$TARGET\" >> \"$LOG\" 2>&1
        osascript -e 'display notification \"Discharged to ${TARGET}% (maintain is paused — re-select target when ready).\" with title \"Not100 Discharge Complete\"' 2>/dev/null || true
    " >/dev/null 2>&1 &
fi
exit 0
