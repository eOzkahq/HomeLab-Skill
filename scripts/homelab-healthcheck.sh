#!/usr/bin/env bash
# Quick health check for NAS-NODE services, Tailscale, Samba, disk, and project ACLs.
set -euo pipefail

echo "=== Service Status ==="
for svc in smbd tailscaled wsdd2 avahi-daemon postgresql; do
  if systemctl list-unit-files | grep -q "^${svc}.service"; then
    status=$(systemctl is-active "$svc" || true)
    printf "  %-15s : %s\n" "$svc" "$status"
  fi
done

echo ""
echo "=== Tailscale IPv4 ==="
tailscale ip -4 2>/dev/null || echo "  Tailscale not connected"

echo ""
echo "=== Disk Usage (/srv/shared) ==="
df -h /srv/shared 2>/dev/null || df -h /

echo ""
echo "=== Samba Config Check ==="
if command -v testparm &>/dev/null; then
  sudo testparm -s >/dev/null && echo "  testparm: OK" || echo "  testparm: FAILED"
fi

echo ""
echo "=== Listening Ports (SMB / DB / SSH) ==="
ss -tulpn | grep -E ':445|:5432|:22|:8080' || true

echo ""
echo "=== Project ACL Isolation Check ==="
for proj in /srv/shared/org/07-Projects/*; do
  [[ -d "$proj" ]] || continue
  base="$(basename "$proj")"
  [[ "$base" == "00-Project-Template" ]] && continue
  if getfacl -p "$proj" 2>/dev/null | grep -q "group:team-internal"; then
    echo "  [WARN] $base still has team-internal ACL!"
  else
    echo "  [OK]   $base is isolated from team-internal"
  fi
done
