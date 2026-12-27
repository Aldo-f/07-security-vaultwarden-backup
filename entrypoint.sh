#!/bin/bash
# CronJob entrypoint: run backup with retries, email/ntfy alert on final failure.
set -uo pipefail
LOG=/tmp/vaultwarden-backup.log
attempt=1
while [ "$attempt" -le 3 ]; do
    echo "--- attempt $attempt/3 $(date '+%Y-%m-%d %H:%M:%S') ---" | tee -a "$LOG"
    bash /app/vaultwarden-backup.sh 2>&1 | tee -a "$LOG"
    rc=${PIPESTATUS[0]}
    if [ "$rc" -eq 0 ]; then
        echo "backup ok"
        exit 0
    fi
    attempt=$((attempt + 1))
    [ "$attempt" -le 3 ] && sleep 30
done
python3 /app/alert.py "$LOG" || echo "alert.py failed" >&2
exit "$rc"
