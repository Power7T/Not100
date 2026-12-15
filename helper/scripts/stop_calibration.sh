#!/bin/bash
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

CALIB_PID="$HOME/.battery/calibrate.pid"

if [ -f "$CALIB_PID" ]; then
    PID=$(cat "$CALIB_PID" 2>/dev/null | tr -d '[:space:]')
    if [ -n "$PID" ] && ps -p "$PID" >/dev/null 2>&1; then
        kill -TERM "$PID" 2>/dev/null || true
        sleep 2
    else
        rm -f "$CALIB_PID"
    fi
fi

osascript -e 'display notification "Battery calibration stopped and maintain limit restored." with title "Not100 Calibration"' 2>/dev/null || true
exit 0
