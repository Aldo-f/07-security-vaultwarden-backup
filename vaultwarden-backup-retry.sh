#!/bin/bash
# vaultwarden-backup-retry.sh
# Runs the vaultwarden backup with retry logic.
# Retries up to MAX_ATTEMPTS times with RETRY_DELAY seconds between attempts.
# Used by crontab so that transient failures (vault down, network issues) don't
# cause a missed backup — it keeps trying until it succeeds.

set -uo pipefail

MAX_ATTEMPTS="${MAX_ATTEMPTS:-5}"
RETRY_DELAY="${RETRY_DELAY:-300}"  # 5 minutes between retries

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SCRIPT="${SCRIPT_DIR}/vaultwarden-backup.sh"
LOG_FILE="${SCRIPT_DIR}/vaultwarden-backup.log"

attempt=1
while [ "$attempt" -le "$MAX_ATTEMPTS" ]; do
    echo "--- Backup attempt $attempt/$MAX_ATTEMPTS at $(date '+%Y-%m-%d %H:%M:%S') ---" >> "$LOG_FILE"

    if bash "$BACKUP_SCRIPT" >> "$LOG_FILE" 2>&1; then
        echo "[ $(date '+%Y-%m-%d %H:%M:%S') ] SUCCESS: Backup completed on attempt $attempt" >> "$LOG_FILE"
        exit 0
    fi

    echo "[ $(date '+%Y-%m-%d %H:%M:%S') ] WARNING: Backup attempt $attempt/$MAX_ATTEMPTS failed" >> "$LOG_FILE"

    if [ "$attempt" -lt "$MAX_ATTEMPTS" ]; then
        echo "[ $(date '+%Y-%m-%d %H:%M:%S') ] Retrying in ${RETRY_DELAY}s..." >> "$LOG_FILE"
        sleep "$RETRY_DELAY"
    fi

    attempt=$((attempt + 1))
done

echo "[ $(date '+%Y-%m-%d %H:%M:%S') ] ERROR: All $MAX_ATTEMPTS backup attempts failed" >> "$LOG_FILE"
exit 1
