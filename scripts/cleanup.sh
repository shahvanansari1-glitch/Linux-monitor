#!/bin/bash
# cleanup.sh — Log & Temp File Cleanup Script

# --- Configuration ---
LOG_DIR="$(dirname "$0")/../logs"
LOG_DIR=$(realpath "$LOG_DIR")
CLEANUP_LOG="$LOG_DIR/cleanup.log"

LOG_RETENTION_DAYS=30
MAX_LOG_SIZE_MB=10
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

mkdir -p "$LOG_DIR"

echo "[$TIMESTAMP] === Cleanup Started ===" | tee -a "$CLEANUP_LOG"

# --- Disk space before cleanup ---
DISK_BEFORE=$(df -h / | awk 'NR==2 {print $4}')
echo "[$TIMESTAMP] Disk available before: $DISK_BEFORE" | tee -a "$CLEANUP_LOG"

# --- Step 1: Delete logs older than 30 days ---
echo "[$TIMESTAMP] Removing logs older than ${LOG_RETENTION_DAYS} days..." | tee -a "$CLEANUP_LOG"

DELETED_COUNT=0
while IFS= read -r -d '' old_file; do
    echo "[$TIMESTAMP] Deleting: $old_file" >> "$CLEANUP_LOG"
    rm -f "$old_file"
    DELETED_COUNT=$((DELETED_COUNT + 1))
done < <(find "$LOG_DIR" -name "*.log" -mtime "+${LOG_RETENTION_DAYS}" -print0 2>/dev/null)

echo "[$TIMESTAMP] Deleted $DELETED_COUNT old log file(s)." | tee -a "$CLEANUP_LOG"

# --- Step 2: Rotate large log files ---
echo "[$TIMESTAMP] Checking for large log files (>${MAX_LOG_SIZE_MB}MB)..." | tee -a "$CLEANUP_LOG"

while IFS= read -r -d '' large_file; do
    FILE_SIZE=$(du -sm "$large_file" | awk '{print $1}')
    ARCHIVE_NAME="${large_file}.${TIMESTAMP}.gz"
    echo "[$TIMESTAMP] Rotating: $large_file (${FILE_SIZE}MB)" | tee -a "$CLEANUP_LOG"
    gzip -c "$large_file" > "$ARCHIVE_NAME" && truncate -s 0 "$large_file"
done < <(find "$LOG_DIR" -name "*.log" -size "+${MAX_LOG_SIZE_MB}M" -not -name "cleanup.log" -print0 2>/dev/null)

# --- Step 3: Remove Python cache files ---
PROJECT_DIR="$(dirname "$0")/.."
PROJECT_DIR=$(realpath "$PROJECT_DIR")

echo "[$TIMESTAMP] Removing Python cache files..." | tee -a "$CLEANUP_LOG"
PYC_COUNT=$(find "$PROJECT_DIR" -type f -name "*.pyc" 2>/dev/null | wc -l)
find "$PROJECT_DIR" -type f -name "*.pyc" -delete 2>/dev/null
find "$PROJECT_DIR" -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null
echo "[$TIMESTAMP] Removed $PYC_COUNT .pyc file(s)." | tee -a "$CLEANUP_LOG"

# --- Disk space after cleanup ---
DISK_AFTER=$(df -h / | awk 'NR==2 {print $4}')
echo "[$TIMESTAMP] Disk available after: $DISK_AFTER" | tee -a "$CLEANUP_LOG"
echo "[$TIMESTAMP] === Cleanup Complete ===" | tee -a "$CLEANUP_LOG"
