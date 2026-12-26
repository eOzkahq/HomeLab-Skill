#!/usr/bin/env bash
# Quick health check for NAS-NODE services, Tailscale, Samba, disk, and project ACLs.
set -euo pipefail

json_output=false
for arg in "$@"; do
  case "$arg" in
    --json) json_output=true ;;
    *)
      printf 'Usage: %s [--json]\n' "$0" >&2
      exit 2
      ;;
  esac
done

service_names=()
service_statuses=()
services_json_states=()
unit_files=$(systemctl list-unit-files 2>/dev/null || true)
for svc in smbd tailscaled wsdd2 avahi-daemon postgresql; do
  if grep -q "^${svc}\.service" <<<"$unit_files"; then
    status=$(systemctl is-active "$svc" || true)
    service_names+=("$svc")
    service_statuses+=("$status")
    if [[ "$status" == "active" ]]; then
      services_json_states+=("active")
    else
      services_json_states+=("inactive")
    fi
  fi
done

tailscale_ipv4=$(tailscale ip -4 2>/dev/null || true)
tailscale_ipv4=${tailscale_ipv4//$'\n'/}

disk_used_pct=$(df -P /srv/shared 2>/dev/null | awk 'NR == 2 { sub(/%$/, "", $5); print $5; exit }') || true
if [[ ! "$disk_used_pct" =~ ^[0-9]+$ ]]; then
  disk_used_pct=$(df -P / | awk 'NR == 2 { sub(/%$/, "", $5); print $5; exit }') || true
fi
if [[ ! "$disk_used_pct" =~ ^[0-9]+$ ]]; then
  disk_used_pct=0
fi

testparm_ok=false
if command -v testparm &>/dev/null; then
  if [[ "$json_output" == true ]]; then
    if testparm -s >/dev/null 2>&1; then
      testparm_ok=true
    fi
  elif sudo testparm -s >/dev/null; then
    testparm_ok=true
  fi
fi

acl_warnings=()
project_names=()
project_statuses=()
for proj in /srv/shared/org/07-Projects/*; do
  [[ -d "$proj" ]] || continue
  base=$(basename "$proj")
  [[ "$base" == "00-Project-Template" ]] && continue
  project_names+=("$base")
  if getfacl -p "$proj" 2>/dev/null | grep -q "group:team-internal"; then
    acl_warnings+=("$base")
    project_statuses+=("warn")
  else
    project_statuses+=("ok")
  fi
done

if [[ "$json_output" == true ]]; then
  python3 - "$tailscale_ipv4" "$disk_used_pct" "$testparm_ok" \
    "${#service_names[@]}" "${service_names[@]}" "${services_json_states[@]}" \
    "${#acl_warnings[@]}" "${acl_warnings[@]}" <<'PY'
import json
import sys

args = sys.argv[1:]
tailscale_ipv4, disk_used_pct, testparm_ok = args[:3]
service_count = int(args[3])
cursor = 4
service_names = args[cursor : cursor + service_count]
cursor += service_count
service_states = args[cursor : cursor + service_count]
cursor += service_count
warning_count = int(args[cursor])
cursor += 1
acl_warnings = args[cursor : cursor + warning_count]

result = {
    "services": dict(zip(service_names, service_states)),
    "tailscale_ipv4": tailscale_ipv4 or None,
    "disk_used_pct": int(disk_used_pct),
    "testparm_ok": testparm_ok == "true",
    "acl_warnings": acl_warnings,
}
print(json.dumps(result))
PY
  exit
fi

echo "=== Service Status ==="
for i in "${!service_names[@]}"; do
  printf "  %-15s : %s\n" "${service_names[$i]}" "${service_statuses[$i]}"
done

echo ""
echo "=== Tailscale IPv4 ==="
if [[ -n "$tailscale_ipv4" ]]; then
  printf '  %s\n' "$tailscale_ipv4"
else
  echo "  Tailscale not connected"
fi

echo ""
echo "=== Disk Usage (/srv/shared) ==="
df -h /srv/shared 2>/dev/null || df -h /

echo ""
echo "=== Samba Config Check ==="
if command -v testparm &>/dev/null; then
  if [[ "$testparm_ok" == true ]]; then
    echo "  testparm: OK"
  else
    echo "  testparm: FAILED"
  fi
fi

echo ""
echo "=== Listening Ports (SMB / DB / SSH) ==="
ss -tulpn | grep -E ':445|:5432|:22|:8080' || true

echo ""
echo "=== Project ACL Isolation Check ==="
for i in "${!project_names[@]}"; do
  if [[ "${project_statuses[$i]}" == warn ]]; then
    echo "  [WARN] ${project_names[$i]} still has team-internal ACL!"
  else
    echo "  [OK]   ${project_names[$i]} is isolated from team-internal"
  fi
done
