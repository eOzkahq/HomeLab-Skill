# 02 — Cross-OS Clickable Drive Mounting (Windows, macOS, Linux & Web)

Goal: Once a user connects to Tailscale, `NAS-NODE` should appear as a native, clickable drive in **File Explorer (Windows)**, **Finder (macOS)**, **Files (Linux)**, or **any browser (Filebrowser)**.

---

## 1. Server-Side Discovery & macOS Optimization (`NAS-NODE`)

### Samba (`[global]` in `/etc/samba/smb.conf`)
```ini
[global]
   min protocol = SMB2
   ea support = yes
   multicast dns register = No
   vfs objects = fruit streams_xattr
   fruit:metadata = stream
   fruit:model = MacSamba
   fruit:veto_appledouble = no
   fruit:nfs_aces = no
   fruit:wipe_intentionally_left_blank_rfork = yes
   fruit:delete_empty_adfiles = yes
   fruit:posix_rename = yes
```
> **Important:** Do not set `vfs objects` inside `[ORG-SHARED]` unless you repeat `fruit streams_xattr`, because a share-level `vfs objects` overrides `[global]`.

### Avahi (macOS & Linux mDNS Discovery)
Create `/etc/avahi/services/smb.service`:
```xml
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
```
Restart services:
```bash
sudo systemctl enable --now avahi-daemon wsdd2
sudo systemctl restart avahi-daemon smbd
```

### Tailscale MagicDNS (Recommended)
In the [Tailscale Admin Console](https://login.tailscale.com/admin/dns), enable **MagicDNS**. Users can then connect to `nas-node` instead of `100.64.0.10`.

---

## 2. Windows 10 / 11 (Persistent `Z:` Drive)

Run in **PowerShell** (or use [mount-windows.ps1](../scripts/mount-windows.ps1)):
```powershell
# 1. Save credentials in Windows Credential Manager (survives reboots)
cmdkey /add:100.64.0.10 /user:<username> /pass:<samba_password>

# 2. Map Z: persistently
net use Z: \\100.64.0.10\ORG-SHARED /persistent:yes
```
- **Result**: Appears under **This PC** as `ORG-SHARED (Z:)`.
- **Stale session / group update fix**:
  ```powershell
  net use Z: /delete /y
  net use Z: \\100.64.0.10\ORG-SHARED /persistent:yes
  ```

---

## 3. macOS (Clickable Drive in Finder & Auto-Mount)

### Interactive Setup (Recommended)
1. Open **Finder** → press **`Cmd + K`**.
2. Enter `smb://100.64.0.10/ORG-SHARED` (or `smb://nas-node/ORG-SHARED`).
3. Enter Samba username/password and check **Remember this password in my keychain**.
4. **Show on Desktop & Sidebar**:
   - **Finder → Settings → General** → check **Connected servers**.
   - **Finder → Settings → Sidebar** → check **Connected servers**.
5. **Auto-mount on Login**:
   - **System Settings → General → Login Items** → drag the mounted `ORG-SHARED` icon into **Open at Login**.

### CLI / Scripted Setup
See [mount-macos.sh](../scripts/mount-macos.sh), or run:
```bash
osascript -e 'mount volume "smb://100.64.0.10/ORG-SHARED"'
```

---

## 4. Linux Desktop (Ubuntu / GNOME / KDE)

### GUI (Quick Bookmark)
- Open **Files (Nautilus)** → **Other Locations** → `smb://100.64.0.10/ORG-SHARED` → enter credentials → right-click mounted share → **Add Bookmark**.

### Permanent `systemd` Automount (`/etc/fstab`)
1. Install CIFS utilities:
   ```bash
   sudo apt install -y cifs-utils
   ```
2. Create credentials file `/root/.smbcredentials` (`chmod 600`):
   ```ini
   username=<username>
   password=<samba_password>
   ```
3. Add to `/etc/fstab`:
   ```text
   //100.64.0.10/ORG-SHARED /mnt/homelab cifs credentials=/root/.smbcredentials,uid=1000,gid=1000,iocharset=utf8,x-systemd.automount,_netdev,noauto 0 0
   ```
4. Mount:
   ```bash
   sudo mkdir -p /mnt/homelab
   sudo systemctl daemon-reload
   sudo mount -a
   ```

---

## 5. Any Browser / Mobile (Filebrowser + Tailscale Serve)

Give users a private, Google-Drive-style web UI over HTTPS (no SMB port needed, works on phones/tablets/Chromebooks):

1. Run the setup helper on `NAS-NODE` (it requires Docker and a connected Tailscale node):
   ```bash
   sudo ./scripts/setup-filebrowser-serve.sh
   ```
   The helper creates `/opt/filebrowser` when needed, persists the Filebrowser database there, and binds the container only to `127.0.0.1:8080`. It recreates the named container on each run so the required binding and restart policy are applied.
2. The helper configures **Tailscale Serve** on HTTPS port `8443` and prints the private URL. Check the proxy status with:
   ```bash
   sudo tailscale serve status
   ```
3. Open the printed `https://<node>.<tailnet>.ts.net:8443` URL from a Tailscale-connected device. Filebrowser is not published on public or LAN interfaces.

---

## 6. Windows SSH Tunnel Loopback

When forwarding a service from a homelab host to Windows, bind the local listener explicitly to IPv4 loopback and open the numeric IPv4 address:

```powershell
ssh -L 127.0.0.1:3000:127.0.0.1:3000 user@nas-node
```

Then browse to `http://127.0.0.1:3000`. Avoid `localhost` for this tunnel: Windows may resolve it to IPv6 `::1`, where another process can already be listening, so the browser can reach the wrong service. Explicitly using `127.0.0.1` for both the local bind and browser target keeps the connection on the intended IPv4 loopback listener. The second `127.0.0.1:3000` is resolved on `nas-node`; replace it with the remote service's actual host-side address and port if needed.
