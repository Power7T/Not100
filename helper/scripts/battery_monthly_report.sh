#!/bin/bash
# battery_monthly_report.sh — monthly battery report
# Auto-runs 1st of each month at 9am via LaunchAgent, or manually anytime

REPORT_DIR="$HOME/.battery/reports"
CSV="$HOME/.battery/battery_usage.csv"
HEALTH_FILE="$HOME/.battery/health_history.json"
MONTH=$(date '+%Y-%m')
MONTH_LABEL=$(date '+%B %Y')
REPORT_FILE="$REPORT_DIR/report_${MONTH}.txt"

mkdir -p "$REPORT_DIR"

# ── Detect CSV schema version ─────────────────────────────────────────────────
NEW_SCHEMA=0
head -1 "$CSV" 2>/dev/null | grep -q "daily_min_soc" && NEW_SCHEMA=1

CUTOFF=$(date -v-30d '+%Y-%m-%d' 2>/dev/null || date --date='30 days ago' '+%Y-%m-%d' 2>/dev/null)

# ── Extract all stats in ONE awk pass → print as KEY=value lines ──────────────
# No temp files. Output captured directly into shell variable.
AWK_OUT=$(awk -F',' -v cutoff="$CUTOFF" -v new="$NEW_SCHEMA" '
NR==1 { next }
$1 >= cutoff {
    pct=$2+0; ac=$3+0; status=$4
    event=(new==1) ? $9 : $7
    total++
    if (ac==1) { ac_total++; ac_pct_sum+=pct }
    if (pct < 20 && ac==0) low_count++
    if (ac==1 && prev_ac==0) sessions++
    if (event=="POWER_CUT")  cuts++
    if (event=="SLEEP_WAKE") wakes++
    if (!first_ts) first_ts=$1
    last_ts=$1
    prev_ac=ac
}
END {
    print "FIRST_TS="  first_ts
    print "LAST_TS="   last_ts
    print "TOTAL="     total+0
    print "AVG_AC="    (ac_total>0 ? int(ac_pct_sum/ac_total) : 0)
    print "SESSIONS="  sessions+0
    print "LOW_COUNT=" low_count+0
    print "CUTS="      cuts+0
    print "WAKES="     wakes+0
}' "$CSV")

# Source the key=value output safely — only valid identifier=value lines
while IFS='=' read -r key val; do
    case "$key" in
        FIRST_TS|LAST_TS|TOTAL|AVG_AC|SESSIONS|LOW_COUNT|CUTS|WAKES)
            printf -v "$key" '%s' "$val" ;;
    esac
done <<< "$AWK_OUT"

# ── Read latest health snapshot ───────────────────────────────────────────────
H_CYCLES="N/A"; H_HEALTH="N/A"; H_QMAX="N/A"; H_DESIGN="N/A"; H_TEMP="N/A"; H_DATE="N/A"; HEALTH_COUNT=0
if [ -f "$HEALTH_FILE" ]; then
    LATEST=$(tail -1 "$HEALTH_FILE")
    H_CYCLES=$(echo "$LATEST" | grep -o '"cycle_count":[0-9]*'  | cut -d':' -f2)
    H_HEALTH=$(echo "$LATEST" | grep -o '"health_pct":[0-9.]*'  | cut -d':' -f2)
    H_QMAX=$(echo   "$LATEST" | grep -o '"qmax_avg_mah":[0-9]*' | cut -d':' -f2)
    H_DESIGN=$(echo "$LATEST" | grep -o '"design_mah":[0-9]*'   | cut -d':' -f2)
    H_TEMP=$(echo   "$LATEST" | grep -o '"temp_c":[0-9.]*'      | cut -d':' -f2)
    H_DATE=$(echo   "$LATEST" | grep -o '"date":"[^"]*"'        | cut -d'"' -f4)
    HEALTH_COUNT=$(wc -l < "$HEALTH_FILE" | tr -d ' ')
fi
if [ -z "$H_DESIGN" ] || [ "$H_DESIGN" = "N/A" ]; then
    H_DESIGN=$(ioreg -n AppleSmartBattery -r 2>/dev/null | awk '/"DesignCapacity" =/{print $3; exit}')
    [ -z "$H_DESIGN" ] && H_DESIGN="N/A"
fi

# ── Generate report ───────────────────────────────────────────────────────────
W=50
generate_report() {
    echo "╔$(printf '═%.0s' $(seq 1 $W))╗"
    printf "║  %-${W}s║\n" "🔋 BATTERY MONTHLY REPORT — $MONTH_LABEL"
    echo "╚$(printf '═%.0s' $(seq 1 $W))╝"
    echo ""
    echo "  Generated : $(date '+%Y-%m-%d %H:%M:%S')"
    echo "  Period    : ${FIRST_TS:-N/A}  →  ${LAST_TS:-N/A}"
    echo "  Data rows : ${TOTAL:-0}  (~every 5 min)"
    echo ""
    printf '─%.0s' $(seq 1 $((W+2))); echo
    echo "  USAGE STATS (last 30 days)"
    printf '─%.0s' $(seq 1 $((W+2))); echo
    echo "  Charge sessions     : ${SESSIONS:-0}"
    echo "  Avg % when on AC    : ${AVG_AC:-N/A}%"
    echo "  Times below 20%     : ${LOW_COUNT:-0} occasions"
    echo "  Power cuts logged   : ${CUTS:-0}"
    echo "  Sleep/Wake events   : ${WAKES:-0}"
    echo ""
    printf '─%.0s' $(seq 1 $((W+2))); echo
    echo "  BATTERY HEALTH (snapshot: $H_DATE)"
    printf '─%.0s' $(seq 1 $((W+2))); echo
    echo "  Cycle count         : ${H_CYCLES} / 1000"
    echo "  Health (Qmax/Design): ${H_HEALTH}%"
    echo "  Qmax avg            : ${H_QMAX} mAh  (design: ${H_DESIGN} mAh)"
    echo "  Battery temp        : ${H_TEMP}°C"
    echo ""
    if [ "${HEALTH_COUNT:-0}" -gt 1 ]; then
        printf '─%.0s' $(seq 1 $((W+2))); echo
        echo "  HEALTH TREND"
        printf '─%.0s' $(seq 1 $((W+2))); echo
        while IFS= read -r line; do
            D=$(echo "$line" | grep -o '"date":"[^"]*"'       | cut -d'"' -f4)
            C=$(echo "$line" | grep -o '"cycle_count":[0-9]*' | cut -d':' -f2)
            H=$(echo "$line" | grep -o '"health_pct":[0-9.]*' | cut -d':' -f2)
            Q=$(echo "$line" | grep -o '"qmax_avg_mah":[0-9]*'| cut -d':' -f2)
            printf "  %s  Cycles: %-4s  Health: %s%%  Qmax: %s mAh\n" "$D" "$C" "$H" "$Q"
        done < "$HEALTH_FILE"
        echo ""
    fi
    printf '═%.0s' $(seq 1 $((W+2))); echo
    echo "  Report saved: $REPORT_FILE"
    printf '═%.0s' $(seq 1 $((W+2))); echo
}

generate_report | tee "$REPORT_FILE"

osascript -e "display notification \"Saved to ~/.battery/reports/report_${MONTH}.txt\" with title \"📊 Monthly Battery Report\"" 2>/dev/null
