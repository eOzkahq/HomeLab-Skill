#!/usr/bin/env bash
# Idempotent setup script for NAS-NODE (Ubuntu Samba + ACLs + Cross-OS Discovery)
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

BASE_DIR="/srv/shared/org"
INTERNAL_GROUP="team-internal"
OWNER_USER="${OWNER_USER:-nasadmin}"
ADMIN_USERS=("nasadmin")

echo "[1/6] Installing Samba, ACLs, WSDD2, Avahi, and Tree..."
apt-get update -qq
apt-get install -y samba acl tree wsdd2 avahi-daemon libnss-mdns

echo "[2/6] Creating company directory structure under $BASE_DIR..."
mkdir -p "$BASE_DIR"/{01-Management,02-Research-Development,03-Engineering,04-Design,05-Marketing,06-Operations,07-Projects,08-Shared-Resources,09-Archives}
mkdir -p "$BASE_DIR/07-Projects/00-Project-Template"/{01-Documentation,02-Research,03-Development,04-Design,05-Testing,06-Deliverables,07-Releases}

echo "[3/6] Creating group $INTERNAL_GROUP and assigning initial members..."
groupadd -f "$INTERNAL_GROUP"
for u in "${ADMIN_USERS[@]}"; do
  if id "$u" &>/dev/null; then
    usermod -aG "$INTERNAL_GROUP" "$u"
  else
    echo "Warning: Linux user '$u' does not exist yet; skipping usermod."
  fi
done

echo "[4/6] Applying ownership, setgid (2770), and default POSIX ACLs..."
chown -R "${OWNER_USER}:${INTERNAL_GROUP}" "$BASE_DIR"
chmod -R 2770 "$BASE_DIR"
setfacl -R -m "g:${INTERNAL_GROUP}:rwX" "$BASE_DIR"
setfacl -R -d -m "u::rwx,g::rwx,g:${INTERNAL_GROUP}:rwx,m::rwx,o::---" "$BASE_DIR"

echo "[5/6] Configuring Avahi SMB service for macOS/Linux discovery..."
mkdir -p /etc/avahi/services
cat <<'EOF' > /etc/avahi/services/smb.service
<?xml version="1.0" standalone='no'?>
<!DOCTYPE service-group SYSTEM "avahi-service.dtd">
<service-group>
    <name replace-wildcards="yes">%h</name>
    <service>
        <type>_smb._tcp</type>
        <port>445</port>
    </service>
    <service>
        <type>_device-info._tcp</type>
        <port>0</port>
        <txt-record>model=Xserve</txt-record>
    </service>
</service-group>
EOF

echo "[6/6] Enabling services..."
systemctl enable --now smbd wsdd2 avahi-daemon
systemctl restart smbd wsdd2 avahi-daemon

echo "Done! Next: ensure /etc/samba/smb.conf matches examples/smb.conf.example, then run: sudo testparm -s"
