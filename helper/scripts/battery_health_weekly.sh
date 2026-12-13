#!/bin/bash
# battery_health_weekly.sh — weekly health snapshot → health_history.json
# Runs every Sunday at 10am via LaunchAgent, or manually anytime

HEALTH_FILE="$HOME/.battery/health_history.json"
DATE=$(date '+%Y-%m-%d')

# ── ioreg single call — parse all fields via awk ──────────────────────────────
IOREG=$(ioreg -n AppleSmartBattery -r 2>/dev/null)

# Parse scalar fields in one awk pass
read CYCLE_COUNT MAX_CAP DESIGN_MAH TEMP_C VOLTAGE_V <<< $(echo "$IOREG" | awk '
    /"CycleCount" =/     { cyc=$3 }
    /"MaxCapacity" =/    { maxc=$3 }
    /"DesignCapacity" =/ { desn=$3 }
    /"Temperature" =/    { temp=$3 }
    /"Voltage" =/        { volt=$3 }
    END { printf "%s %s %s %.1f %.3f", cyc, maxc, desn, temp/100, volt/1000 }
')

# DailyMinSoc / DailyMaxSoc from nested BatteryData
DAILY_MIN=$(echo "$IOREG" | grep -o '"DailyMinSoc"=[0-9]*'  | grep -o '[0-9]*$' | head -1)
DAILY_MAX=$(echo "$IOREG" | grep -o '"DailyMaxSoc"=[0-9]*'  | grep -o '[0-9]*$' | head -1)

# Qmax tuple (4752,4746,4755) — parse and average via awk
QMAX_STR=$(echo "$IOREG" | grep -o '"Qmax"=([0-9,]*)' | grep -o '([0-9,]*)' | tr -d '()')
if [ -n "$QMAX_STR" ] && [ "${DESIGN_MAH:-0}" -gt 0 ] 2>/dev/null; then
    read QMAX_AVG HEALTH_PCT <<< $(echo "$QMAX_STR $DESIGN_MAH" | awk -F'[, ]' '
        { avg=int(($1+$2+$3)/3); printf "%d %.1f", avg, ($4+0 > 0) ? (avg*100)/$4 : 0 }
    ')
else
    QMAX_AVG="${DESIGN_MAH:-0}"
    HEALTH_PCT="100.0"
fi

# Bail out cleanly if ioreg returned no battery scalar fields
if [ -z "$CYCLE_COUNT" ] || [ -z "$DESIGN_MAH" ]; then
    echo "⚠️ Unable to read battery data from ioreg — skipping snapshot"
    exit 1
fi
[ -z "$DAILY_MIN" ] && DAILY_MIN=0
[ -z "$DAILY_MAX" ] && DAILY_MAX=0

# ── Append JSON line (skip if today already recorded) ────────────────────────
JSON_LINE="{\"date\":\"$DATE\",\"cycle_count\":$CYCLE_COUNT,\"max_capacity_pct\":$MAX_CAP,\"design_mah\":$DESIGN_MAH,\"qmax_avg_mah\":$QMAX_AVG,\"temp_c\":$TEMP_C,\"voltage_v\":$VOLTAGE_V,\"daily_min_soc\":$DAILY_MIN,\"daily_max_soc\":$DAILY_MAX,\"health_pct\":$HEALTH_PCT}"
if [ -f "$HEALTH_FILE" ] && grep -q "\"date\":\"$DATE\"" "$HEALTH_FILE"; then
    echo "ℹ️  Snapshot for $DATE already exists — updating in place"
    # Replace existing entry for today with fresh data
    grep -v "\"date\":\"$DATE\"" "$HEALTH_FILE" > "${HEALTH_FILE}.tmp" && mv "${HEALTH_FILE}.tmp" "$HEALTH_FILE"
fi
echo "$JSON_LINE" >> "$HEALTH_FILE"

# ── Console summary ───────────────────────────────────────────────────────────
echo "✅ Weekly health snapshot saved — $DATE"
echo "   Cycles: $CYCLE_COUNT | Health: ${HEALTH_PCT}% | Qmax: ${QMAX_AVG} mAh | Temp: ${TEMP_C}°C | Voltage: ${VOLTAGE_V}V"
echo "   DailyMinSoc: ${DAILY_MIN}% | DailyMaxSoc: ${DAILY_MAX}%"

# ── macOS notification ────────────────────────────────────────────────────────
osascript -e "display notification \"Health: ${HEALTH_PCT}% | Cycles: ${CYCLE_COUNT} | Qmax: ${QMAX_AVG} mAh | Temp: ${TEMP_C}°C\" with title \"🔋 Weekly Battery Health\"" 2>/dev/null

# ── Show history trend ────────────────────────────────────────────────────────
ENTRY_COUNT=$(wc -l < "$HEALTH_FILE" 2>/dev/null | tr -d ' ')
if [ "${ENTRY_COUNT:-0}" -gt 1 ]; then
    echo ""
    echo "── Health History (last 4 snapshots) ──────────────────"
    tail -4 "$HEALTH_FILE" | while IFS= read -r line; do
        D=$(echo "$line" | grep -o '"date":"[^"]*"'      | cut -d'"' -f4)
        C=$(echo "$line" | grep -o '"cycle_count":[0-9]*' | cut -d':' -f2)
        H=$(echo "$line" | grep -o '"health_pct":[0-9.]*' | cut -d':' -f2)
        Q=$(echo "$line" | grep -o '"qmax_avg_mah":[0-9]*'| cut -d':' -f2)
        printf "   %s  Cycles: %s  Health: %s%%  Qmax: %s mAh\n" "$D" "$C" "$H" "$Q"
    done
fi
