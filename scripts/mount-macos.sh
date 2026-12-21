#!/usr/bin/env bash
# Mount ORG-SHARED in macOS Finder over Tailscale.
# Usage: ./mount-macos.sh [server_ip_or_magicdns] [share_name]
set -euo pipefail

SERVER="${1:-100.64.0.10}"
SHARE="${2:-ORG-SHARED}"
SMB_URL="smb://${SERVER}/${SHARE}"

echo "Mounting ${SMB_URL} in Finder..."
osascript -e "mount volume \"${SMB_URL}\""

echo ""
echo "Mounted! To make it appear as a clickable drive & auto-mount on login:"
echo "  1. Finder -> Settings -> General & Sidebar -> enable 'Connected servers'"
echo "  2. System Settings -> General -> Login Items -> drag '${SHARE}' into 'Open at Login'"
