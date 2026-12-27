# AGENTS.md — Vaultwarden Backup (Encrypted Daily Export to Google Drive)

## OVERVIEW
Automated daily encrypted Vaultwarden vault export to Google Drive with GFS retention (7 daily, 5 weekly, 12 monthly). Runs via cron at 03:30. Requires `bw` (Bitwarden CLI), `rclone` (Google Drive), `jq` (JSON validation). Script: `vaultwarden-backup.sh`.

## STRUCTURE
```
07-security-vaultwarden-backup/
├── docs/                  # MkDocs documentation source
├── install.sh             # Idempotent setup (installs deps, checks prereqs, sets cron)
├── mkdocs.yml             # MkDocs site config (Material theme)
├── vaultwarden-backup.sh  # Main backup script (daily 03:30, GFS retention)
├── vaultwarden-backup.log # Backup run log (append-only)
├── .env                   # Local env vars (gitignored)
├── .env.example           # Env template
└── .gitignore             # Ignores .env, logs, backups
```

## WHERE TO LOOK
| Task | Location |
|------|----------|
| Edit backup script | `07-security-vaultwarden-backup/vaultwarden-backup.sh` |
| Run setup | `07-security-vaultwarden-backup/install.sh` |
| Configure env | `07-security-vaultwarden-backup/.env` (from `.env.example`) |
| Documentation | `07-security-vaultwarden-backup/docs/` |
| Backup log | `07-security-vaultwarden-backup/vaultwarden-backup.log` |
| Cron entry | `crontab -l` (tag: `# HOME: vaultwarden-backup`) |

## CONVENTIONS
- Config via `.env`: `BACKUP_DIR`, `PASS_FILE`, `REMOTE`, `RETENTION_DAYS/WEEKS/MONTHS`, `USE_7Z`, `BW_SERVER_URL`
- `PASS_FILE` defaults to `~/.vaultwarden-password.txt` — never commit it (gitignored)
- `REMOTE` format: `google-drive:/key/vaultwarden` (rclone remote name `google-drive`)
- Cron: `30 3 * * *` (daily 03:30), output appended to `vaultwarden-backup.log`
- GFS retention: 7 daily, 5 weekly, 12 monthly (configurable via env)
- Optional 7z AES-256 compression: `USE_7Z=1` (requires `7z` in PATH)
- `set -euo pipefail` — script fails fast on any error
- Secrets cleanup: `unset BW_PASSWORD` before exit
- Paths: use `__HOME__` macro, never `/home/aldo` literals

## ANTI-PATTERNS
- ❌ Commit `.env` or password file (gitignored)
- ❌ Hardcode master password in script or env
- ❌ Run backup manually without `--test` flag first (use `install.sh --test`)
- ❌ Skip `jq` validation (export must be valid encrypted JSON)
- ❌ Hardcode `/home/aldo` — use `__HOME__` macro

## COMMANDS
```bash
# Install deps + set cron (idempotent)
cd ~/dev/07-security-vaultwarden-backup && ./install.sh

# Test run (real export + upload, no cron change)
./install.sh --test

# Manual run
./vaultwarden-backup.sh

# Check log
tail -50 vaultwarden-backup.log

# Verify rclone remote
rclone listremotes

# Check cron
crontab -l | grep vaultwarden-backup
```