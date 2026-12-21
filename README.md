<div align="center">

# HomeLab-Skill

**The one-stop AI Agent Skill for Ubuntu Samba + Tailscale NAS storage, cross-OS clickable network drives (Windows, macOS, Linux), POSIX ACL project isolation, and purely free cloud GPU bridging (Kaggle, Google Colab, Hugging Face ZeroGPU).**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square)](./LICENSE)
[![Skill Spec](https://img.shields.io/badge/Agent_Skill-SKILL.md-8b5cf6?style=flat-square)](./SKILL.md)
[![Platforms](https://img.shields.io/badge/OS-Ubuntu_%7C_Windows_%7C_macOS_%7C_Linux-238636?style=flat-square)](#cross-os-drive-support)
[![Free GPUs](https://img.shields.io/badge/Cloud_GPU-Kaggle_%7C_Colab_%7C_ZeroGPU-orange?style=flat-square)](#free-cloud-gpu-bridge)

</div>

---

## Why This Skill Exists

Most homelab guides break in production on two things: **permission leaks** (Samba `force group` or inherited `setfacl` defaults exposing restricted project folders) and **fragmented client UX** (shares that work on Windows but crawl or break on macOS Finder, or cloud GPU notebooks that can't reach private NAS storage).

**HomeLab-Skill** gives any AI coding assistant (Antigravity, Claude Code, Codex, Cursor, Windsurf) a complete, battle-tested runbook and ready-to-run scripts to provision, mount, secure, and automate the entire stack.

---

## Architecture

```mermaid
flowchart LR
    W["Windows (wsdd2 + Z: Drive)"] --> TS["Tailscale Mesh VPN (Zero Public Ports)"]
    M["macOS (Avahi + vfs_fruit Finder)"] --> TS
    L["Linux (systemd CIFS Automount)"] --> TS
    B["Any Browser (Filebrowser + Tailscale Serve)"] --> TS
    G["Free Cloud GPUs (Kaggle / Colab Userspace Tailscale)"] --> TS
    TS --> NAS["Ubuntu NAS Node (Samba + POSIX ACLs + UFW)"]
```

---

## 30-Second Install

Add `HomeLab-Skill` to your AI coding agent:

- **Antigravity (Workspace):**
  ```bash
  git clone https://github.com/eozkahq/HomeLab-Skill .agents/skills/homelab-skill
  ```
- **Antigravity (Global):**
  ```bash
  git clone https://github.com/eozkahq/HomeLab-Skill ~/.gemini/config/skills/homelab-skill
  ```
- **Claude Code / Codex:**
  ```bash
  git clone https://github.com/eozkahq/HomeLab-Skill ~/.claude/skills/homelab-skill
  ```
- **Skills CLI (`npx skills`):**
  ```bash
  npx skills add https://github.com/eozkahq/HomeLab-Skill
  ```

---

## When AI Agents Should Activate This Skill

| User Intent / Problem | What This Skill Handles | Script / Reference |
| :--- | :--- | :--- |
| *"Set up an Ubuntu NAS with department & project folders"* | Creates directory tree, `team-internal` group, `2770` setgid, and default POSIX ACLs | [setup-nas-node.sh](./scripts/setup-nas-node.sh) |
| *"Isolate a project folder so only its team can access it"* | Strips inherited `team-internal` ACLs (`setfacl -R -b`) and applies project-only group ACLs | [create-project.sh](./scripts/create-project.sh) |
| *"Make my NAS appear as a clickable drive on Windows/Mac/Linux"* | Configures `wsdd2`, `avahi-daemon`, Samba `vfs_fruit`, persistent `Z:` drive, Finder Login Items, and `Filebrowser` | [02-cross-os-drive-mounting.md](./references/02-cross-os-drive-mounting.md) |
| *"Onboard a team member without giving SSH/sudo access"* | Creates `--shell /usr/sbin/nologin` Linux account + individual `smbpasswd` | [add-smb-user.sh](./scripts/add-smb-user.sh) |
| *"Connect free Google Colab / Kaggle GPUs to my homelab"* | Runs Tailscale userspace networking (`--tun=userspace-networking` + SOCKS5) for `rsync` & private GPU APIs | [colab-kaggle-tailscale-gpu.ipynb](./examples/colab-kaggle-tailscale-gpu.ipynb) |
| *"Harden, back up, and audit my homelab"* | Tailscale-only UFW firewall (`445/tcp`), `pg_dumpall` + `restic`/`rsync` backups, and ACL leak audit | [homelab-healthcheck.sh](./scripts/homelab-healthcheck.sh) |

---

## Cross-OS Drive Support

- **Windows 10/11:** `wsdd2` Network Discovery + [mount-windows.ps1](./scripts/mount-windows.ps1) (`cmdkey` + `net use Z: /persistent:yes`).
- **macOS:** `avahi-daemon` (`_smb._tcp` + `model=Xserve`) + Samba `vfs_fruit` & `streams_xattr` + [mount-macos.sh](./scripts/mount-macos.sh).
- **Linux Desktop:** GNOME/Nautilus bookmarks + `x-systemd.automount,_netdev` `/etc/fstab` config.
- **Browser / Mobile:** `Filebrowser` on `127.0.0.1:8080` exposed privately over HTTPS via `tailscale serve`.

---

## Free Cloud GPU Bridge

Includes a verified, **no-credit-card** GPU reference ([03-free-gpu-and-tailscale-bridge.md](./references/03-free-gpu-and-tailscale-bridge.md)):

- **Kaggle Notebooks:** Dual NVIDIA T4 (2× 16 GB VRAM), ~30 GPU hrs/week, phone verification only.
- **Google Colab (Free):** NVIDIA T4 (16 GB VRAM), Google account only.
- **Hugging Face ZeroGPU:** Time-sliced high-VRAM inference for Gradio demos.

---

## Repository Structure

```text
HomeLab-Skill/
├── SKILL.md                                  # Agent skill entry point (frontmatter + playbooks)
├── llms.txt                                  # Machine-readable index for LLM crawlers & RAG
├── README.md                                 # Human & GitHub overview
├── LICENSE                                   # MIT License
├── references/
│   ├── 01-storage-and-acls.md                # Ubuntu NAS tree, Samba & POSIX ACL isolation
│   ├── 02-cross-os-drive-mounting.md         # Windows, macOS, Linux & Filebrowser mounting
│   ├── 03-free-gpu-and-tailscale-bridge.md   # Free GPU tiers & Tailscale userspace bridge
│   └── 04-homelab-automation-security.md     # UFW firewall, Tailscale SSH, backups & health checks
├── scripts/
│   ├── setup-nas-node.sh                     # Idempotent Ubuntu NAS + discovery setup
│   ├── create-project.sh                     # Isolated project folder + group + clean ACLs
│   ├── add-smb-user.sh                       # Non-sudo Samba user onboarding
│   ├── homelab-healthcheck.sh                # Service, port, disk & ACL leak diagnostics
│   ├── mount-windows.ps1                     # Persistent Windows Z: drive mapper
│   └── mount-macos.sh                        # macOS Finder SMB mount helper
└── examples/
    ├── smb.conf.example                      # Annotated Samba config with vfs_fruit
    └── colab-kaggle-tailscale-gpu.ipynb      # Kaggle/Colab -> Tailscale -> NAS sync notebook
```

---

## License

MIT — see [LICENSE](./LICENSE).
