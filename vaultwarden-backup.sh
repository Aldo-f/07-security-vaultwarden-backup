#!/bin/bash
# vaultwarden-google-drive-backup (simplified)
# Exports Vaultwarden vault to a plain JSON and uploads it to Google Drive.
#
# Usage: ./vaultwarden-backup.sh
# Requires: python3, rclone configured for Google Drive, jq (for validation)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load .env file if it exists
if [ -f "${PROJECT_DIR}/.env" ]; then
    set -a
    source "${PROJECT_DIR}/.env"
    set +a
fi

BACKUP_DIR="${BACKUP_DIR:-/mnt/HDD1/backups/vaultwarden}"
REMOTE="${REMOTE:-google-drive-aldo:/key/vaultwarden}"

TIMESTAMP=$(date +%Y%m%d%H%M%S)
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# Prerequisites
command -v python3 >/dev/null 2>&1 || { log "ERROR: python3 not found"; exit 1; }
command -v jq >/dev/null 2>&1 || { log "ERROR: jq not found"; exit 1; }
command -v rclone >/dev/null 2>&1 || { log "ERROR: rclone not found"; exit 1; }

export BW_SERVER_URL="${BW_SERVER_URL:-https://vault.aldof.duckdns.org}"
[ -n "${BW_CLIENT_ID:-}" ] || { log "ERROR: BW_CLIENT_ID not set"; exit 1; }
[ -n "${BW_CLIENT_SECRET:-}" ] || { log "ERROR: BW_CLIENT_SECRET not set"; exit 1; }

mkdir -p "$BACKUP_DIR"

# Export vault to plain JSON
EXPORT_FILE="$BACKUP_DIR/bitwarden_export_${TIMESTAMP}.json"
python3 "${PROJECT_DIR}/export_vault.py" "$EXPORT_FILE"
chmod 600 "$EXPORT_FILE"

# Validate
if [ ! -s "$EXPORT_FILE" ]; then
    log "ERROR: Exported file is empty"
    exit 1
fi
if ! jq -e 'type == "object" and .encrypted == true' "$EXPORT_FILE" >/dev/null 2>&1; then
    log "ERROR: Exported file is not a valid encrypted JSON object"
    exit 1
fi

# Upload plain JSON to Google Drive
rclone copy "$EXPORT_FILE" "$REMOTE"
log "Uploaded $EXPORT_FILE to $REMOTE"

# Clean up secrets
unset BW_PASSWORD
unset BW_PASS_TEMP

log "Backup complete — uploaded $EXPORT_FILE to $REMOTE"