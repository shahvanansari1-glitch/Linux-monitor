#!/bin/bash
# memory.sh — RAM & Swap Usage Monitor

# --- Configuration ---
LOG_DIR="$(dirname "$0")/../logs"
LOG_FILE="$LOG_DIR/memory.log"
ALERT_THRESHOLD=85
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

mkdir -p "$LOG_DIR"

# --- Read memory info from /proc/meminfo ---
MEM_TOTAL=$(grep MemTotal /proc/meminfo | awk '{print $2}')
MEM_AVAILABLE=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
SWAP_TOTAL=$(grep SwapTotal /proc/meminfo | awk '{print $2}')
SWAP_FREE=$(grep SwapFree /proc/meminfo | awk '{print $2}')

# --- Convert kB to MB ---
MEM_TOTAL_MB=$((MEM_TOTAL / 1024))
MEM_AVAILABLE_MB=$((MEM_AVAILABLE / 1024))
MEM_USED_MB=$(( (MEM_TOTAL - MEM_AVAILABLE) / 1024 ))
SWAP_TOTAL_MB=$((SWAP_TOTAL / 1024))
SWAP_FREE_MB=$((SWAP_FREE / 1024))
SWAP_USED_MB=$(( (SWAP_TOTAL - SWAP_FREE) / 1024 ))

# --- Calculate percentages ---
MEM_USAGE_PCT=$(( (MEM_TOTAL - MEM_AVAILABLE) * 100 / MEM_TOTAL ))

if [[ "$SWAP_TOTAL" -gt 0 ]]; then
    SWAP_USAGE_PCT=$(( (SWAP_TOTAL - SWAP_FREE) * 100 / SWAP_TOTAL ))
else
    SWAP_USAGE_PCT=0
fi

# --- Log entries ---
RAM_ENTRY="[$TIMESTAMP] RAM  — Total: ${MEM_TOTAL_MB}MB | Used: ${MEM_USED_MB}MB | Available: ${MEM_AVAILABLE_MB}MB | Usage: ${MEM_USAGE_PCT}%"
SWAP_ENTRY="[$TIMESTAMP] SWAP — Total: ${SWAP_TOTAL_MB}MB | Used: ${SWAP_USED_MB}MB | Free: ${SWAP_FREE_MB}MB | Usage: ${SWAP_USAGE_PCT}%"

echo "$RAM_ENTRY" | tee -a "$LOG_FILE"
echo "$SWAP_ENTRY" | tee -a "$LOG_FILE"

# --- Alerts ---
if [[ "$MEM_USAGE_PCT" -gt "$ALERT_THRESHOLD" ]]; then
    echo "[$TIMESTAMP] ALERT: RAM usage is ${MEM_USAGE_PCT}% -- above ${ALERT_THRESHOLD}%!" | tee -a "$LOG_FILE"
fi

if [[ "$SWAP_USED_MB" -gt 0 ]]; then
    echo "[$TIMESTAMP] WARNING: Swap is in use (${SWAP_USED_MB}MB). Server may be low on RAM." | tee -a "$LOG_FILE"
fi
