#!/usr/bin/env python3
import sys
import os
import json
import urllib.request
import urllib.parse
import ssl

server_url = os.environ.get("BW_SERVER_URL", "https://vault.aldof.duckdns.org").rstrip("/")
client_id = os.environ.get("BW_CLIENT_ID")
client_secret = os.environ.get("BW_CLIENT_SECRET")
output_file = sys.argv[1] if len(sys.argv) > 1 else None

if not client_id or not client_secret or not output_file:
    sys.stderr.write("Usage: export_vault.py <output_file>\n")
    sys.exit(1)

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

# 1. Request access token
token_url = f"{server_url}/identity/connect/token"
token_data = urllib.parse.urlencode({
    'grant_type': 'client_credentials',
    'client_id': client_id,
    'client_secret': client_secret,
    'scope': 'api',
    'device_type': '3',
    'device_identifier': 'vaultwarden-backup',
    'device_name': 'vaultwarden-backup',
}).encode('utf-8')

req = urllib.request.Request(token_url, data=token_data, headers={'Content-Type': 'application/x-www-form-urlencoded', 'Bitwarden-Client-Version': '2026.10.2'})
try:
    with urllib.request.urlopen(req, context=ctx, timeout=30) as resp:
        res = json.loads(resp.read().decode('utf-8'))
        access_token = res['access_token']
except Exception as e:
    sys.stderr.write(f"ERROR: Failed to authenticate with Vaultwarden API: {e}\n")
    sys.exit(1)

headers = {
    'Authorization': f'Bearer {access_token}',
    'Accept': 'application/json',
}

# 2. Fetch ciphers
req_ciphers = urllib.request.Request(f"{server_url}/api/ciphers", headers=headers)
with urllib.request.urlopen(req_ciphers, context=ctx, timeout=60) as resp:
    ciphers_data = json.loads(resp.read().decode('utf-8')).get('data', [])

# 3. Fetch folders
req_folders = urllib.request.Request(f"{server_url}/api/folders", headers=headers)
with urllib.request.urlopen(req_folders, context=ctx, timeout=30) as resp:
    folders_data = json.loads(resp.read().decode('utf-8')).get('data', [])

export_data = {
    "encrypted": True,
    "folders": folders_data,
    "items": ciphers_data,
}

with open(output_file, 'w', encoding='utf-8') as f:
    json.dump(export_data, f, indent=2)

print(f"Export complete: {len(ciphers_data)} items, {len(folders_data)} folders")
