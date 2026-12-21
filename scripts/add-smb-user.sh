#!/usr/bin/env bash
# Onboard a new OrgHub team member (non-sudo Linux account + Samba password + team-internal).
# Usage: sudo ./add-smb-user.sh <username> [extra_project_group ...]
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0 <username> [extra_groups...]" >&2
  exit 1
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: sudo $0 <username> [extra_project_group ...]" >&2
  exit 1
fi

USERNAME="$1"
shift
EXTRA_GROUPS=("$@")

if ! id "$USERNAME" &>/dev/null; then
  echo "Creating non-login Linux user '$USERNAME' (no sudo access)..."
  adduser --disabled-password --gecos "" --shell /usr/sbin/nologin "$USERNAME"
else
  echo "Linux user '$USERNAME' already exists."
fi

usermod -aG team-internal "$USERNAME"
echo "Added '$USERNAME' to team-internal."

for grp in "${EXTRA_GROUPS[@]}"; do
  groupadd -f "$grp"
  usermod -aG "$grp" "$USERNAME"
  echo "Added '$USERNAME' to $grp."
done

echo "Set Samba password for '$USERNAME':"
smbpasswd -a "$USERNAME"
smbpasswd -e "$USERNAME"

echo "Done! Remember to share NAS-NODE with this user in Tailscale Admin Console."
