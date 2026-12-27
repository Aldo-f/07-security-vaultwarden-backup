#!/usr/bin/env python3
"""Send a Vaultwarden-backup failure alert email via existing SMTP settings.

Env: SMTP_HOST, SMTP_PORT (587), SMTP_SECURITY (starttls|ssl|none),
     SMTP_USERNAME, SMTP_PASSWORD, SMTP_FROM, ALERT_TO.
Usage: alert.py [logfile]   (log tail is included, secrets are not)
     alert.py --test        (send a test alert)
"""
import os, smtplib, ssl, sys, urllib.request
from datetime import datetime
from email.message import EmailMessage

def main() -> int:
    test = "--test" in sys.argv
    log_tail = ""
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if args and os.path.isfile(args[0]):
        with open(args[0], encoding="utf-8", errors="replace") as f:
            log_tail = "".join(f.readlines()[-30:])
    # Optional ntfy push (NTFY_URL=https://ntfy.sh/<topic> or self-hosted)
    ntfy = os.environ.get("NTFY_URL", "")
    if ntfy:
        try:
            req = urllib.request.Request(ntfy, data=(f"Vaultwarden backup {'test alert' if test else 'FAILED'} at {datetime.now().isoformat(timespec='seconds')}\n" + log_tail[-1000:]).encode(),
                                         headers={"Title": "vaultwarden-backup " + ("test" if test else "FAILED"), "Priority": "high"})
            urllib.request.urlopen(req, timeout=15)
            print("ntfy alert sent")
        except Exception as e:
            print(f"ntfy alert failed: {e}", file=sys.stderr)
    host = os.environ.get("SMTP_HOST", "")
    to = os.environ.get("ALERT_TO", "")
    if not host or not to:
        print("alert: SMTP_HOST/ALERT_TO not set, skipping", file=sys.stderr)
        return 0
    msg = EmailMessage()
    msg["Subject"] = ("[vaultwarden-backup] TEST alert" if test
                      else "[vaultwarden-backup] FAILED")
    msg["From"] = os.environ.get("SMTP_FROM", to)
    msg["To"] = to
    body = [f"Vaultwarden backup {'test alert' if test else 'FAILED'} "
            f"at {datetime.now().isoformat(timespec='seconds')} (pi5)."]
    if log_tail:
        body += ["", "Last log lines:", log_tail]
    msg.set_content("\n".join(body))
    port = int(os.environ.get("SMTP_PORT", "587"))
    security = os.environ.get("SMTP_SECURITY", "starttls").lower()
    ctx = ssl.create_default_context()
    if security == "ssl":
        server = smtplib.SMTP_SSL(host, port, context=ctx, timeout=30)
    else:
        server = smtplib.SMTP(host, port, timeout=30)
        if security == "starttls":
            server.starttls(context=ctx)
    with server:
        user = os.environ.get("SMTP_USERNAME", "")
        if user:
            server.login(user, os.environ.get("SMTP_PASSWORD", ""))
        server.send_message(msg)
    print(f"alert sent to {to}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
