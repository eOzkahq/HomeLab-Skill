# 04 — Homelab Automation, Backups & Security Hardening

## 1. Lock Down SMB to Tailscale Only (UFW Firewall)

Ensure Samba (`445/tcp`) is reachable **only** over the `tailscale0` interface, never on public WAN or untrusted LANs:

```bash
# Allow SSH & Tailscale UDP
sudo ufw allow 41641/udp
sudo ufw allow in on tailscale0 to any port 445 proto tcp
sudo ufw allow in on tailscale0 to any port 22 proto tcp

# Optional: allow LAN discovery only on your trusted local subnet (replace eth0/subnet)
# sudo ufw allow in on eth0 to any port 3702 proto udp   # wsdd2
# sudo ufw allow in on eth0 to any port 5353 proto udp   # Avahi mDNS

sudo ufw enable
sudo ufw status verbose
```

## 2. Enable Tailscale SSH

Manage SSH access via Tailscale ACLs instead of juggling `~/.ssh/authorized_keys` across devices:
```bash
sudo tailscale up --ssh
```

## 3. Automated Backups (Files + PostgreSQL)

Keep `/srv/shared/org` backups separate from PostgreSQL dumps.

### Daily Cron / Systemd Backup Script (`/usr/local/sbin/homelab-backup.sh`)
```bash
#!/usr/bin/env bash
set -euo pipefail

BACKUP_ROOT="/var/backups/homelab"
DATE="$(date +%F)"
mkdir -p "$BACKUP_ROOT/pg" "$BACKUP_ROOT/files"

# 1. PostgreSQL logical dump (all databases)
sudo -u postgres pg_dumpall | gzip > "$BACKUP_ROOT/pg/pg_all_${DATE}.sql.gz"
find "$BACKUP_ROOT/pg" -type f -mtime +14 -delete

# 2. Incremental file sync (or replace with restic/borg for encrypted offsite snapshots)
rsync -a --delete /srv/shared/org/ "$BACKUP_ROOT/files/OrgHub/"
```

> **Tip:** For encrypted, deduplicated offsite backups (e.g., Backblaze B2, S3, or another Tailscale node), use **`restic`**:
> `restic -r sftp:backup-node:/backups/homelab backup /srv/shared/org`

## 4. Secrets Hygiene

- **Never** commit Tailscale auth keys (`tskey-auth-...`), Samba passwords, or `.env` files to Git.
- For team-wide secret management across homelab services, consider **Infisical** (`Infisical/infisical`) or encrypted `.env` files.
- Before pushing any homelab config repo to GitHub, scan for leaked secrets:
  ```bash
  trufflehog filesystem . --only-verified
  ```

## 5. Health & Port Monitoring

Run [homelab-healthcheck.sh](../scripts/homelab-healthcheck.sh) manually or via a daily cron/systemd timer to verify:
- `smbd`, `tailscaled`, `wsdd2`, `avahi-daemon`, and `postgresql` are `active`.
- Listening sockets (`ss -tulpn`) match expected ports (`445`, `5432`, etc.).
- Disk usage on `/srv/shared` is below 85%.
- `testparm -s` passes cleanly and `getfacl` on restricted projects does not include `team-internal`.
