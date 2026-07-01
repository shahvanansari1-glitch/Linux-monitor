#!/bin/bash
# disk_usage.sh — Disk Usage Monitor

# --- Configuration ---
LOG_DIR="$(dirname "$0")/../logs"
LOG_FILE="$LOG_DIR/disk_usage.log"
ALERT_THRESHOLD=80
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

mkdir -p "$LOG_DIR"

echo "[$TIMESTAMP] === Disk Usage Report ===" | tee -a "$LOG_FILE"

# --- Loop over all real filesystems ---
df -h --output=source,size,used,avail,pcent,target | grep -v "^Filesystem\|^tmpfs\|^devtmpfs\|^udev\|^none" | \
while IFS= read -r line; do
    USAGE_PCT=$(echo "$line" | awk '{print $5}' | tr -d '%')
    MOUNT=$(echo "$line" | awk '{print $6}')
    SOURCE=$(echo "$line" | awk '{print $1}')
    SIZE=$(echo "$line" | awk '{print $2}')
    USED=$(echo "$line" | awk '{print $3}')
    AVAIL=$(echo "$line" | awk '{print $4}')

    if ! [[ "$USAGE_PCT" =~ ^[0-9]+$ ]]; then
        continue
    fi

    ENTRY="[$TIMESTAMP] $MOUNT ($SOURCE) — Size: $SIZE | Used: $USED | Avail: $AVAIL | Usage: ${USAGE_PCT}%"
    echo "$ENTRY" | tee -a "$LOG_FILE"

    if [[ "$USAGE_PCT" -ge "$ALERT_THRESHOLD" ]]; then
        echo "[$TIMESTAMP] ALERT: Disk '$MOUNT' is ${USAGE_PCT}% full! Only ${AVAIL} remaining." | tee -a "$LOG_FILE"
    fi
done

echo "[$TIMESTAMP] === End of Report ===" | tee -a "$LOG_FILE"
