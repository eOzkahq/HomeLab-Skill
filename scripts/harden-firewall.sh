#!/usr/bin/env bash
# Configure UFW so Samba (445/tcp) and SSH (22/tcp) are reachable only over tailscale0.
set -euo pipefail

LAN_IFACE=""
DRY_RUN=false
ALLOW_DOCKER_METRICS=false

usage() {
  cat <<EOF
Usage: sudo $0 [--lan-iface <iface>] [--allow-docker-metrics] [--dry-run] [-h|--help]

Options:
  --lan-iface <iface>  Allow wsdd2 (3702/udp) and Avahi (5353/udp) on the given LAN interface.
  --allow-docker-metrics  Allow Docker bridge traffic from 172.16.0.0/12 to Node Exporter on TCP 9100.
  --dry-run            Print the UFW commands without applying any changes.
  -h, --help           Show this help message and exit.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lan-iface)
      if [[ $# -lt 2 || -z "${2:-}" ]]; then
        echo "Error: --lan-iface requires an interface name." >&2
        usage >&2
        exit 1
      fi
      LAN_IFACE="$2"
      shift 2
      ;;
    --lan-iface=*)
      LAN_IFACE="${1#*=}"
      if [[ -z "$LAN_IFACE" ]]; then
        echo "Error: --lan-iface requires an interface name." >&2
        usage >&2
        exit 1
      fi
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --allow-docker-metrics)
      ALLOW_DOCKER_METRICS=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option '$1'." >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -n "$LAN_IFACE" && ! "$LAN_IFACE" =~ ^[a-zA-Z0-9_.:-]+$ ]]; then
  echo "Error: invalid interface name '$LAN_IFACE'." >&2
  exit 1
fi

if [[ "$DRY_RUN" == false && $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

if [[ "$DRY_RUN" == false ]] && ! command -v ufw >/dev/null 2>&1; then
  echo "Error: 'ufw' is not installed. Install it first (e.g., sudo apt-get install -y ufw)." >&2
  exit 1
fi

if [[ ! -d /sys/class/net/tailscale0 ]]; then
  if [[ "$DRY_RUN" == true ]]; then
    echo "[dry-run] Warning: interface 'tailscale0' not detected; live run would abort to prevent lockout." >&2
  else
    echo "Error: interface 'tailscale0' not found. Connect Tailscale before enabling UFW to prevent SSH/SMB lockout." >&2
    exit 1
  fi
fi

if [[ -n "$LAN_IFACE" && ! -d "/sys/class/net/${LAN_IFACE}" ]]; then
  if [[ "$DRY_RUN" == true ]]; then
    echo "[dry-run] Warning: LAN interface '${LAN_IFACE}' not detected on this host." >&2
  else
    echo "Error: LAN interface '${LAN_IFACE}' not found." >&2
    exit 1
  fi
fi

run_ufw() {
  if [[ "$DRY_RUN" == true ]]; then
    printf '[dry-run] ufw'
    printf ' %q' "$@"
    printf '\n'
  else
    ufw "$@"
  fi
}

run_ufw default deny incoming
run_ufw default allow outgoing
run_ufw allow 41641/udp
run_ufw allow in on tailscale0 to any port 445 proto tcp
run_ufw allow in on tailscale0 to any port 22 proto tcp

if [[ -n "$LAN_IFACE" ]]; then
  run_ufw allow in on "$LAN_IFACE" to any port 3702 proto udp
  run_ufw allow in on "$LAN_IFACE" to any port 5353 proto udp
fi

if [[ "$ALLOW_DOCKER_METRICS" == true ]]; then
  run_ufw allow from 172.16.0.0/12 to any port 9100 proto tcp
fi

run_ufw --force enable
run_ufw status verbose
