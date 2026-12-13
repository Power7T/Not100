#!/bin/bash

LOG_FILE="$HOME/.battery/battery_usage.csv"

if [ ! -f "$LOG_FILE" ] || [ "$(wc -l < "$LOG_FILE")" -le 1 ]; then
    echo "Not enough data yet. Logger runs every 5 minutes — check back later."
    exit 1
fi

echo "======================================"
echo "       BATTERY USAGE REPORT"
echo "======================================"
echo ""

# Period
FIRST=$(tail -n +2 "$LOG_FILE" | head -1 | cut -d',' -f1)
LAST=$(tail -n +2 "$LOG_FILE" | tail -1 | cut -d',' -f1)
TOTAL=$(tail -n +2 "$LOG_FILE" | wc -l | tr -d ' ')
echo "Period  : $FIRST  →  $LAST"
echo "Entries : $TOTAL  (~every 5 min)"
echo ""

# Current state
echo "--------------------------------------"
echo " CURRENT STATE"
echo "--------------------------------------"
tail -1 "$LOG_FILE" | while IFS=',' read -r ts pct ac status volt temp daily_min daily_max event; do
    [ "$ac" = "1" ] && AC_STR="On AC power" || AC_STR="On battery ONLY"
    echo " Battery : $pct%"
    echo " Power   : $AC_STR"
    echo " Status  : $status"
    echo " Voltage : $volt"
done
echo ""

# Power cuts
CUT_COUNT=$(grep "POWER_CUT" "$LOG_FILE" 2>/dev/null | wc -l | tr -d ' ')
RESTORE_COUNT=$(grep "POWER_RESTORED" "$LOG_FILE" 2>/dev/null | wc -l | tr -d ' ')

echo "--------------------------------------"
echo " POWER CUT EVENTS  ($CUT_COUNT detected)"
echo "--------------------------------------"
if [ "$CUT_COUNT" -gt 0 ]; then
    echo " When             | Battery % at cut"
    echo " -----------------|-----------------"
    grep "POWER_CUT" "$LOG_FILE" | while IFS=',' read -r ts pct ac status volt temp daily_min daily_max event; do
        printf " %-18s|  %s%%  (%s°C)\n" "$ts" "$pct" "$temp"
    done
else
    echo " No power cuts detected yet."
fi
echo ""

echo "--------------------------------------"
echo " POWER RESTORED EVENTS  ($RESTORE_COUNT detected)"
echo "--------------------------------------"
if [ "$RESTORE_COUNT" -gt 0 ]; then
    echo " When             | Battery % at restore"
    echo " -----------------|--------------------"
    grep "POWER_RESTORED" "$LOG_FILE" | while IFS=',' read -r ts pct ac status volt temp daily_min daily_max event; do
        printf " %-18s|  %s%%\n" "$ts" "$pct"
    done
else
    echo " No restore events detected yet."
fi
echo ""

# Battery % range while on battery only
echo "--------------------------------------"
echo " BATTERY DRAIN PATTERN (off AC)"
echo "--------------------------------------"
ON_BATTERY=$(awk -F',' 'NR>1 && $3=="0"' "$LOG_FILE")
BATTERY_COUNT=$(echo "$ON_BATTERY" | grep -v '^$' | wc -l | tr -d ' ')
if [ "$BATTERY_COUNT" -gt 1 ]; then
    MIN_PCT=$(echo "$ON_BATTERY" | cut -d',' -f2 | sort -n | head -1)
    MAX_PCT=$(echo "$ON_BATTERY" | cut -d',' -f2 | sort -n | tail -1)
    echo " Times off AC      : $BATTERY_COUNT readings"
    echo " Highest % off AC  : $MAX_PCT%"
    echo " Lowest % off AC   : $MIN_PCT%  ← lowest battery during power cuts"
    echo ""
    echo " Tip: If lowest % is near 20%, consider plugging in earlier"
    echo "      or set maintain higher (e.g. battery maintain 60)"
else
    echo " No off-AC data yet."
fi
echo ""

echo "--------------------------------------"
echo " TEMPERATURE"
echo "--------------------------------------"
TEMPS=$(tail -n +2 "$LOG_FILE" | cut -d',' -f6 | grep -E '^[0-9]' | sort -n)
TEMP_COUNT=$(echo "$TEMPS" | grep -v '^$' | wc -l | tr -d ' ')
if [ "$TEMP_COUNT" -gt 1 ]; then
    TEMP_MIN=$(echo "$TEMPS" | head -1)
    TEMP_MAX=$(echo "$TEMPS" | tail -1)
    TEMP_NOW=$(tail -1 "$LOG_FILE" | cut -d',' -f6)
    echo " Current  : ${TEMP_NOW}°C"
    echo " Min seen : ${TEMP_MIN}°C"
    echo " Max seen : ${TEMP_MAX}°C"
    echo ""
    # Warn if temp ever exceeded 35°C (Apple's danger threshold)
    HOT=$(echo "$TEMPS" | awk -F. '$1 >= 35' | wc -l | tr -d ' ')
    if [ "$HOT" -gt 0 ]; then
        echo " ⚠️  Battery exceeded 35°C $HOT times — heat is degrading your battery"
        echo "    Ensure ventilation, avoid soft surfaces"
    else
        echo " Temperature healthy — never exceeded 35°C"
    fi
else
    echo " Not enough temperature data yet."
fi
echo ""

ACTIVE_MAINTAIN=$(cat "$HOME/.battery/maintain.percentage" 2>/dev/null | tr -d '[:space:]')
if [[ "$ACTIVE_MAINTAIN" =~ ^[0-9]+(-[0-9]+)?$ ]]; then
    LIMIT_LABEL="${ACTIVE_MAINTAIN}%"
else
    LIMIT_LABEL="${ACTIVE_MAINTAIN:-not set}"
fi

echo "--------------------------------------"
echo " RECOMMENDATIONS"
echo "--------------------------------------"
if [ "$CUT_COUNT" -gt 2 ]; then
    echo " Power cuts are FREQUENT in your area."
    echo " Current maintain limit: ${LIMIT_LABEL}"
    echo " Suggestion: raise maintain to 60% if you need"
    echo "             more backup during cuts."
    echo "   Run: battery maintain 60"
elif [ "$CUT_COUNT" -gt 0 ]; then
    echo " Occasional power cuts detected."
    echo " Current maintain limit: ${LIMIT_LABEL}."
else
    echo " No power cuts detected. Current maintain limit: ${LIMIT_LABEL}."
fi
echo ""
echo " Run this anytime: bash ~/.battery/battery_analyze.sh"
echo "======================================"
