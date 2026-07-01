#!/bin/bash
# backup.sh — Directory Backup Script

# --- Configuration ---
SOURCE_DIR="$(dirname "$0")/../"
SOURCE_DIR=$(realpath "$SOURCE_DIR")

BACKUP_DIR="$(dirname "$0")/../backups"
BACKUP_DIR=$(realpath "$BACKUP_DIR")

LOG_DIR="$(dirname "$0")/../logs"
LOG_FILE="$LOG_DIR/backup.log"

KEEP_LAST=7
TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
BACKUP_NAME="backup_${TIMESTAMP}.tar.gz"
BACKUP_PATH="$BACKUP_DIR/$BACKUP_NAME"

mkdir -p "$BACKUP_DIR"
mkdir -p "$LOG_DIR"

echo "[$TIMESTAMP] Starting backup of: $SOURCE_DIR" | tee -a "$LOG_FILE"

# --- Create the backup ---
tar -czf "$BACKUP_PATH" \
    --exclude="$BACKUP_DIR" \
    --exclude="*.log" \
    --exclude="*/__pycache__" \
    --exclude="*/.git" \
    -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" 2>>"$LOG_FILE"

TAR_EXIT_CODE=$?

if [[ "$TAR_EXIT_CODE" -eq 0 ]]; then
    BACKUP_SIZE=$(du -sh "$BACKUP_PATH" | awk '{print $1}')
    echo "[$TIMESTAMP] SUCCESS: $BACKUP_NAME created (Size: $BACKUP_SIZE)" | tee -a "$LOG_FILE"
else
    echo "[$TIMESTAMP] ERROR: Backup failed with exit code $TAR_EXIT_CODE" | tee -a "$LOG_FILE"
    exit 1
fi

# --- Remove old backups, keep only last 7 ---
BACKUP_COUNT=$(ls -1 "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | wc -l)

if [[ "$BACKUP_COUNT" -gt "$KEEP_LAST" ]]; then
    DELETE_COUNT=$(( BACKUP_COUNT - KEEP_LAST ))
    ls -1t "$BACKUP_DIR"/backup_*.tar.gz | tail -n "$DELETE_COUNT" | while read -r old_backup; do
        echo "[$TIMESTAMP] Deleting old backup: $(basename "$old_backup")" | tee -a "$LOG_FILE"
        rm -f "$old_backup"
    done
fi

echo "[$TIMESTAMP] Backup complete." | tee -a "$LOG_FILE"
ls -lh "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null
