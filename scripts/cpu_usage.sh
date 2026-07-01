#!/bin/bash
# cpu_usage.sh — CPU Usage Monitor

# --- Configuration ---
LOG_DIR="$(dirname "$0")/../logs"
LOG_FILE="$LOG_DIR/cpu_usage.log"
ALERT_THRESHOLD=80
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# --- Make sure logs folder exists ---
mkdir -p "$LOG_DIR"

# --- Get CPU Usage using /proc/stat ---
read -r cpu user nice system idle iowait irq softirq steal _ < /proc/stat
sleep 1
read -r cpu2 user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 _ < /proc/stat

PREV_IDLE=$((idle + iowait))
CURR_IDLE=$((idle2 + iowait2))
PREV_TOTAL=$((user + nice + system + idle + iowait + irq + softirq + steal))
CURR_TOTAL=$((user2 + nice2 + system2 + idle2 + iowait2 + irq2 + softirq2 + steal2))

TOTAL_DIFF=$((CURR_TOTAL - PREV_TOTAL))
IDLE_DIFF=$((CURR_IDLE - PREV_IDLE))

CPU_USAGE=$(( (TOTAL_DIFF - IDLE_DIFF) * 100 / TOTAL_DIFF ))

# --- Load averages ---
LOAD_1MIN=$(awk '{print $1}' /proc/loadavg)
LOAD_5MIN=$(awk '{print $2}' /proc/loadavg)
LOAD_15MIN=$(awk '{print $3}' /proc/loadavg)

# --- Number of CPU cores ---
CPU_CORES=$(nproc)

# --- Build log entry ---
LOG_ENTRY="[$TIMESTAMP] CPU Usage: ${CPU_USAGE}% | Load Avg (1m/5m/15m): ${LOAD_1MIN} / ${LOAD_5MIN} / ${LOAD_15MIN} | Cores: ${CPU_CORES}"

# --- Write to log and print to screen ---
echo "$LOG_ENTRY" | tee -a "$LOG_FILE"

# --- Alert if CPU is too high ---
if [[ "$CPU_USAGE" -gt "$ALERT_THRESHOLD" ]]; then
    echo "[$TIMESTAMP] ALERT: CPU usage is ${CPU_USAGE}% -- above ${ALERT_THRESHOLD}%!" | tee -a "$LOG_FILE"
fi


