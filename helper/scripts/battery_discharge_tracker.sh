#!/bin/bash
# battery_discharge_tracker.sh — tracks discharge rate, flags anomalies (>15%/hr)

STATE_FILE="$HOME/.battery/.discharge_prev"
LOG="$HOME/.battery/discharge_tracker.log"
ANOMALY_THRESHOLD=15    # %/hr considered abnormal
MIN_ELAPSED=240         # seconds — skip if too recent (< 4 min)

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }

# Cap log at 2 MB
if [ -f "$LOG" ] && [ "$(stat -f%z "$LOG" 2>/dev/null || echo 0)" -gt 2000000 ]; then
    tail -n 1000 "$LOG" > "${LOG}.tmp" && mv "${LOG}.tmp" "$LOG"
fi

# ── Read current state ────────────────────────────────────────────────────────
PMSET=$(pmset -g batt 2>/dev/null)
PERCENT=$(echo "$PMSET" | grep -oE '[0-9]+%' | head -1 | tr -d '%')
ON_AC=$(echo "$PMSET" | grep -c "AC Power" | tr -d '[:space:]')
[ -z "$ON_AC" ] && ON_AC=0
[ -z "$PERCENT" ] && exit 0
NOW=$(date '+%s')

# ── On AC power — reset state once when transitioning to AC ──────────────────
if [ "$ON_AC" -gt 0 ]; then
    if [ -f "$STATE_FILE" ]; then
        rm -f "$STATE_FILE"
        echo "$(timestamp) - — On AC power, drain tracking reset" >> "$LOG"
    fi
    exit 0
fi

# ── On battery — calculate drain rate ────────────────────────────────────────
if [ -f "$STATE_FILE" ]; then
    PREV=$(cat "$STATE_FILE")
    PREV_EPOCH=$(echo "$PREV" | cut -d',' -f1)
    PREV_PCT=$(echo "$PREV"   | cut -d',' -f2)

    # Guard: valid integers
    if ! [[ "$PREV_EPOCH" =~ ^[0-9]+$ ]] || ! [[ "$PREV_PCT" =~ ^[0-9]+$ ]]; then
        echo "$NOW,$PERCENT" > "$STATE_FILE"
        exit 0
    fi

    ELAPSED=$(( NOW - PREV_EPOCH ))
    DROP=$(( PREV_PCT - PERCENT ))

    # Skip if too recent
    if [ "$ELAPSED" -lt "$MIN_ELAPSED" ]; then
        exit 0
    fi

    if [ "$DROP" -le 0 ]; then
        echo "$(timestamp) - — ${PERCENT}% (no drop since last check, ${ELAPSED}s elapsed)" >> "$LOG"
        echo "$NOW,$PERCENT" > "$STATE_FILE"
        exit 0
    fi

    # Rate %/hr and anomaly check — all via single awk call (no bc)
    read RATE MINS IS_ANOMALY <<< $(awk -v drop="$DROP" -v elapsed="$ELAPSED" -v thresh="$ANOMALY_THRESHOLD" '
        BEGIN {
            rate = (drop * 3600) / elapsed
            mins = int(elapsed / 60)
            printf "%.1f %d %d", rate, mins, (rate > thresh) ? 1 : 0
        }
    ')

    if [ "$IS_ANOMALY" = "1" ]; then
        echo "$(timestamp) - ⚠️  HIGH drain: ${RATE}%/hr (dropped ${DROP}% in ${MINS}min, now ${PERCENT}%)" >> "$LOG"
        # Notification and sound disabled at user request; background behavior unchanged.
        # osascript -e "display notification \"High drain: ${RATE}%/hr — dropped ${DROP}% in ${MINS} min\" with title \"⚠️ Battery Drain Alert\" sound name \"Basso\"" 2>/dev/null
    else
        echo "$(timestamp) - ✅ Normal drain: ${RATE}%/hr (${PERCENT}% remaining, -${DROP}% in ${MINS}min)" >> "$LOG"
    fi
fi

# Save current state for next run
echo "$NOW,$PERCENT" > "$STATE_FILE"
