#!/bin/bash
# calibration_progress.sh
# Reads battery.log to determine current calibration phase + % progress.

LOG="$HOME/.battery/battery.log"

PERCENT=$(pmset -g batt 2>/dev/null | grep -oE '[0-9]+%' | head -1 | tr -d '%')
[ -z "$PERCENT" ] && PERCENT=0

CALIB_LOG=$(awk '/(=== Calibration starting|Starting calibration)/{found=1; buf=""} found{buf=buf"\n"$0} END{print buf}' "$LOG" 2>/dev/null)

if echo "$CALIB_LOG" | grep -qE "Phase 5/5:|Recovering main"; then
    echo "PHASE=5|LABEL=Phase 5/5: Restoring limits…|PCT=$PERCENT|PROG=100|COLOR=#27AE60"

elif echo "$CALIB_LOG" | grep -qE "Phase 4/5:|Discharging to 80|Battery at.*target 80"; then
    PROG=$(awk -v pct="$PERCENT" 'BEGIN{
        done = (100 - pct)
        total = 20
        p = int((done/total)*100)
        if(p<0) p=0
        if(p>100) p=100
        print p
    }')
    echo "PHASE=4|LABEL=Phase 4/5: Discharging 100→80%|PCT=$PERCENT|PROG=$PROG|COLOR=#3498DB"

elif echo "$CALIB_LOG" | grep -qE "Phase 3/5:|reached 100%, maintaining"; then
    HOLD_DONE=$(echo "$CALIB_LOG" | grep -oE 'Hold — [0-9]+/12' | tail -1 | grep -oE '[0-9]+' | head -1)
    if [ -n "$HOLD_DONE" ]; then
        MINS_LEFT=$(( (12 - HOLD_DONE) * 5 ))
        [ "$MINS_LEFT" -lt 0 ] && MINS_LEFT=0
        PROG=$(( HOLD_DONE * 100 / 12 ))
        [ "$PROG" -gt 100 ] && PROG=100
        echo "PHASE=3|LABEL=Phase 3/5: Holding at 100% (${MINS_LEFT}min left)|PCT=$PERCENT|PROG=$PROG|COLOR=#9B59B6"
    else
        REACHED_LINE=$(echo "$CALIB_LOG" | grep -E "Phase 3/5: Holding at 100%|reached 100%, maintaining" | tail -1)
        TS=$(echo "$REACHED_LINE" | grep -oE '[0-9]+/[0-9]+/[0-9]+-[0-9]+:[0-9]+:[0-9]+')
        if [ -n "$TS" ]; then
            MONTH=$(echo "$TS" | cut -d'/' -f1)
            DAY=$(echo "$TS"   | cut -d'/' -f2)
            YEAR=$(echo "$TS"  | cut -d'/' -f3 | cut -d'-' -f1)
            TIME=$(echo "$TS"  | cut -d'-' -f2)
            REACHED_EPOCH=$(date -j -f "%m/%d/%y-%H:%M:%S" "${MONTH}/${DAY}/${YEAR}-${TIME}" '+%s' 2>/dev/null)
            NOW_EPOCH=$(date '+%s')
            ELAPSED=$(( NOW_EPOCH - REACHED_EPOCH ))
            MINS_ELAPSED=$(( ELAPSED / 60 ))
            MINS_LEFT=$(( 60 - MINS_ELAPSED ))
            [ "$MINS_LEFT" -lt 0 ] && MINS_LEFT=0
            PROG=$(( ELAPSED * 100 / 3600 ))
            [ "$PROG" -gt 100 ] && PROG=100
            echo "PHASE=3|LABEL=Phase 3/5: Holding at 100% (${MINS_LEFT}min left)|PCT=$PERCENT|PROG=$PROG|COLOR=#9B59B6"
        else
            echo "PHASE=3|LABEL=Phase 3/5: Holding at 100% (1hr)|PCT=$PERCENT|PROG=0|COLOR=#9B59B6"
        fi
    fi

elif echo "$CALIB_LOG" | grep -qE "Phase 2/5:|checking if at 100%"; then
    PROG=$(awk -v pct="$PERCENT" 'BEGIN{
        done = pct - 15
        total = 85
        p = int((done/total)*100)
        if(p<0) p=0
        if(p>100) p=100
        print p
    }')
    if echo "$CALIB_LOG" | tail -10 | grep -q "Charging stalled at 80%" && [ "$PERCENT" -eq 80 ]; then
        echo "PHASE=2|LABEL=Phase 2/5: Paused at 80% (use Charge to Full)|PCT=$PERCENT|PROG=$PROG|COLOR=#F39C12"
    elif echo "$CALIB_LOG" | tail -10 | grep -q "AC disconnected"; then
        echo "PHASE=2|LABEL=Phase 2/5: AC unplugged! Plug in charger|PCT=$PERCENT|PROG=$PROG|COLOR=#E74C3C"
    else
        echo "PHASE=2|LABEL=Phase 2/5: Charging to 100%|PCT=$PERCENT|PROG=$PROG|COLOR=#3498DB"
    fi

elif echo "$CALIB_LOG" | grep -qE "Phase 1/5: (Discharging|Beginning|[0-9]+%)|Discharging to 15|Battery at.*target 15"; then
    START_PCT=$(echo "$CALIB_LOG" | grep -E "Discharging to 15% \(?from [0-9]+" | tail -1 | grep -oE 'from [0-9]+' | grep -oE '[0-9]+')
    [ -z "$START_PCT" ] && START_PCT=60
    PROG=$(awk -v pct="$PERCENT" -v start="$START_PCT" 'BEGIN{
        total = start - 15
        if (total <= 0) { print 100; exit }
        done = start - pct
        p = int((done/total)*100)
        if(p<0) p=0
        if(p>100) p=100
        print p
    }')
    echo "PHASE=1|LABEL=Phase 1/5: Discharging to 15%|PCT=$PERCENT|PROG=$PROG|COLOR=#E67E22"

elif echo "$CALIB_LOG" | grep -qE "=== Calibration starting|Starting calibration"; then
    echo "PHASE=0|LABEL=Starting calibration…|PCT=$PERCENT|PROG=0|COLOR=#F39C12"
else
    echo "PHASE=0|LABEL=Calibration initialising…|PCT=$PERCENT|PROG=0|COLOR=#F39C12"
fi
