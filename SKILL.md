---
name: homelab-skill
description: >-
  Complete one-stop homelabbing, Ubuntu NAS, cross-OS network drive, and free cloud GPU automation skill.
  Use when setting up or managing an Ubuntu Samba + Tailscale file server or NAS,
  configuring POSIX ACLs (`setfacl`) with per-project isolation, mounting persistent clickable network drives
  on Windows (`net use Z:`, `wsdd2`), macOS (Finder SMB, `avahi-daemon`, `vfs_fruit`), and Linux (`systemd` CIFS automount),
  exposing private web drives via Tailscale Serve + Filebrowser, bridging purely free online GPUs
  (Kaggle Dual T4, Google Colab T4, Hugging Face ZeroGPU) to homelab storage via Tailscale userspace networking,
  or automating homelab UFW firewalls, Tailscale SSH, backups (`restic`/`pg_dumpall`), and health checks.
---

# HomeLab Skill (Storage, Cross-OS Drives, Tailscale & Free Cloud GPUs)

A universal AI agent skill for provisioning, securing, mounting, and automating a Tailscale-backed Ubuntu homelab (`NAS-NODE` architecture) and bridging it with purely free online GPU compute.

## When to Activate

- Setting up or auditing Ubuntu Samba shares, department/project folders, or POSIX ACLs.
- Making a homelab share appear as a persistent, clickable drive on **Windows**, **macOS**, or **Linux**.
- Onboarding new team members (non-sudo Linux accounts, `smbpasswd`, Tailscale machine sharing).
- Connecting **Google Colab** or **Kaggle Notebooks** to homelab storage or serving private GPU APIs over Tailscale.
- Hardening a homelab (Tailscale-only UFW firewall, Tailscale SSH, secrets hygiene, backups, health checks).

---

## Core Architecture & Golden Rules

1. **Zero Public Exposure**: Bind SMB (`445/tcp`) to the `tailscale0` interface only. Never expose Samba to the public internet.
2. **Project Isolation Fix (Critical)**:
   - Never set `force group = team-internal` on a share that contains restricted project folders—it overrides folder-level group ownership.
   - When creating a restricted project under a shared parent (e.g., `07-Projects/ProjectAlpha`), **strip inherited ACLs first** (`setfacl -R -b`) before applying the project group ACL (`proj-alpha`), otherwise `team-internal` retains access.
3. **Cross-OS Discovery & Performance**:
   - **Windows**: `wsdd2` (WS-Discovery) + `cmdkey` + `net use Z: ... /persistent:yes`.
   - **macOS**: `avahi-daemon` (`_smb._tcp`) + Samba `vfs_fruit` & `streams_xattr` + Finder Keychain/Login Items.
   - **Any Browser**: `Filebrowser` on `127.0.0.1:8080` exposed privately via `tailscale serve`.
4. **Free GPU Bridging**:
   - Cloud notebooks lack `/dev/net/tun` and kernel CIFS mounts. Use `tailscaled --tun=userspace-networking --socks5-server=localhost:1055 --state=mem:` with an **ephemeral** Tailscale auth key, then sync via `rclone` (SFTP over SOCKS5) or `smbprotocol`.
5. **Secrets Hygiene**:
   - Never commit Tailscale auth keys, Samba passwords, or API tokens. Use environment variables, Colab/Kaggle Secrets, or a secrets manager (e.g., Infisical) and scan repos with `trufflehog` if sharing.

---

## Workflow Playbooks

### 1. Provision or Repair the Ubuntu Storage Hub (`NAS-NODE`)
1. Read [Storage & ACLs Reference](./references/01-storage-and-acls.md) for the full folder layout, `smb.conf`, and ACL model.
2. Run or adapt [setup-nas-node.sh](./scripts/setup-nas-node.sh) on the Ubuntu host.
3. Verify with `testparm -s`, `getfacl /srv/shared/org`, and `getfacl /srv/shared/org/07-Projects/<Project>`.

### 2. Add Users or Isolated Projects
- **New user**: Run [add-smb-user.sh](./scripts/add-smb-user.sh) (`--shell /usr/sbin/nologin`, no `sudo`, individual `smbpasswd`), then share the node in Tailscale Admin Console.
- **New isolated project**: Run [create-project.sh](./scripts/create-project.sh) `<ProjectName>` to create the group, strip inherited ACLs, copy `00-Project-Template`, and lock permissions.

### 3. Mount as a Clickable Drive on Client Machines
Consult [Cross-OS Drive Mounting Reference](./references/02-cross-os-drive-mounting.md):
- **Windows**: Run [mount-windows.ps1](./scripts/mount-windows.ps1) to store credentials and map `Z:` persistently.
- **macOS**: Run [mount-macos.sh](./scripts/mount-macos.sh) or use `Cmd + K` in Finder with Keychain + Login Items.
- **Linux**: Use `gio mount` / Nautilus bookmark or `/etc/fstab` with `x-systemd.automount,_netdev`.

### 4. Bridge Purely Free Online GPUs
Consult [Free GPU & Tailscale Bridge Reference](./references/03-free-gpu-and-tailscale-bridge.md) and use [colab-kaggle-tailscale-gpu.ipynb](./examples/colab-kaggle-tailscale-gpu.ipynb):
- **Kaggle Notebooks** (Dual T4, ~30 GPU hrs/week, phone verification, no card) — best for training.
- **Google Colab** (T4, dynamic quota, Google account only, no card) — best for quick prototyping.
- **Hugging Face ZeroGPU** (time-sliced high-VRAM inference, no card) — best for Gradio demos.

### 5. Harden, Monitor & Back Up
Consult [Automation & Security Reference](./references/04-homelab-automation-security.md) and run [homelab-healthcheck.sh](./scripts/homelab-healthcheck.sh) to verify `smbd`, `tailscaled`, `wsdd2`, `avahi-daemon`, `postgresql`, disk space, and listening ports.

---

## Directory Map

- [llms.txt](./llms.txt) — Machine-readable skill index for AI crawlers and RAG
- [references/01-storage-and-acls.md](./references/01-storage-and-acls.md) — Directory hierarchy, Samba config, POSIX ACLs, and isolation fixes
- [references/02-cross-os-drive-mounting.md](./references/02-cross-os-drive-mounting.md) — Windows, macOS, Linux, and Web (Filebrowser) drive setup
- [references/03-free-gpu-and-tailscale-bridge.md](./references/03-free-gpu-and-tailscale-bridge.md) — Purely free GPU comparison + Tailscale userspace bridge & APIs
- [references/04-homelab-automation-security.md](./references/04-homelab-automation-security.md) — Firewall, Tailscale SSH, backups, secrets hygiene, and monitoring
- [scripts/setup-nas-node.sh](./scripts/setup-nas-node.sh) — Full Ubuntu host provisioning script
- [scripts/create-project.sh](./scripts/create-project.sh) — Isolated project folder + group + ACL creator
- [scripts/add-smb-user.sh](./scripts/add-smb-user.sh) — Non-sudo Samba user onboarding
- [scripts/homelab-healthcheck.sh](./scripts/homelab-healthcheck.sh) — Service, port, disk, and ACL diagnostics
- [scripts/mount-windows.ps1](./scripts/mount-windows.ps1) — Persistent Windows `Z:` drive mapper
- [scripts/mount-macos.sh](./scripts/mount-macos.sh) — macOS SMB mounter & Login Item helper
- [examples/smb.conf.example](./examples/smb.conf.example) — Annotated `smb.conf` with `vfs_fruit`
- [examples/colab-kaggle-tailscale-gpu.ipynb](./examples/colab-kaggle-tailscale-gpu.ipynb) — Ready-to-run Kaggle/Colab Tailscale + GPU bridge notebook
