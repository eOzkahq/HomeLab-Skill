# 01 — Storage Architecture, Samba & POSIX ACLs (`NAS-NODE`)

## Directory Layout

Root share path: `/srv/shared` (exposed via Samba as `[ORG-SHARED]`).

```text
/srv/shared/org/
├── 01-Management/              # Internal (or restricted later via dedicated group)
├── 02-Research-Development/    # Internal (team-internal)
├── 03-Engineering/             # Internal (team-internal)
├── 04-Design/                  # Internal (team-internal)
├── 05-Marketing/               # Internal (team-internal)
├── 06-Operations/              # Internal (team-internal)
├── 07-Projects/
│   ├── 00-Project-Template/    # Standard template (copied for each new project)
│   │   ├── 01-Documentation/
│   │   ├── 02-Research/
│   │   ├── 03-Development/
│   │   ├── 04-Design/
│   │   ├── 05-Testing/
│   │   ├── 06-Deliverables/
│   │   └── 07-Releases/
│   └── <ProjectName>/          # Isolated per-project group (e.g., proj-alpha)
├── 08-Shared-Resources/        # Internal (team-internal)
└── 09-Archives/                # Internal (team-internal)
```

---

## Critical Permission Pitfalls (Why Naive Setups Leak)

1. **`force group = team-internal` in `[ORG-SHARED]`**:
   - **Bug**: Forces every file/directory created over Samba—even inside `07-Projects/ProjectAlpha`—to be owned by `team-internal`.
   - **Fix**: Omit `force group` on `[ORG-SHARED]`. Rely on the **setgid bit (`2770`)** + **default POSIX ACLs** so new files inherit the parent folder's group.
2. **Inherited Default ACLs on Restricted Projects**:
   - **Bug**: Setting `setfacl -R -d -m g:team-internal:rwx /srv/shared/org` causes any new folder created under `07-Projects/` to inherit `g:team-internal:rwx`. Adding `g:proj-alpha:rwX` *without* removing `team-internal` leaves `ProjectAlpha` readable/writable by all `team-internal` members!
   - **Fix**: Always strip existing ACLs (`sudo setfacl -R -b <project_dir>`) before applying the project-specific group ACLs.
3. **Traversing `07-Projects/`**:
   - Project-only contributors who are *also* in `team-internal` can traverse `/srv/shared/org/07-Projects/`. If you ever add an external contractor who is *not* in `team-internal`, give them `x` (traverse) on `/srv/shared/org` and `/srv/shared/org/07-Projects` or create a dedicated `[PROJECT-ALPHA]` share pointing directly to `/srv/shared/org/07-Projects/ProjectAlpha`.

---

## Exact Setup Commands (Ubuntu)

### 1. Install Required Packages
```bash
sudo apt update
sudo apt install -y samba acl tree wsdd2 avahi-daemon libnss-mdns
```

### 2. Create Directory Structure
```bash
sudo mkdir -p /srv/shared/org/{01-Management,02-Research-Development,03-Engineering,04-Design,05-Marketing,06-Operations,07-Projects,08-Shared-Resources,09-Archives}
sudo mkdir -p /srv/shared/org/07-Projects/00-Project-Template/{01-Documentation,02-Research,03-Development,04-Design,05-Testing,06-Deliverables,07-Releases}
```

### 3. Internal Group & Permissions
```bash
sudo groupadd -f team-internal
sudo usermod -aG team-internal nasadmin
sudo usermod -aG team-internal member1

sudo chown -R nasadmin:team-internal /srv/shared/org
sudo chmod -R 2770 /srv/shared/org
sudo setfacl -R -m g:team-internal:rwX /srv/shared/org
sudo setfacl -R -d -m u::rwx,g::rwx,g:team-internal:rwx,m::rwx,o::--- /srv/shared/org
```

### 4. Isolated Project Folder (Example: `ProjectAlpha`)
```bash
sudo groupadd -f proj-alpha
sudo usermod -aG proj-alpha nasadmin
sudo usermod -aG proj-alpha member1

sudo cp -r /srv/shared/org/07-Projects/00-Project-Template /srv/shared/org/07-Projects/ProjectAlpha

# Strip inherited team-internal ACLs first!
sudo setfacl -R -b /srv/shared/org/07-Projects/ProjectAlpha
sudo chown -R nasadmin:proj-alpha /srv/shared/org/07-Projects/ProjectAlpha
sudo chmod -R 2770 /srv/shared/org/07-Projects/ProjectAlpha
sudo setfacl -R -m g:proj-alpha:rwX /srv/shared/org/07-Projects/ProjectAlpha
sudo setfacl -R -d -m u::rwx,g::rwx,g:proj-alpha:rwx,m::rwx,o::--- /srv/shared/org/07-Projects/ProjectAlpha
```

### 5. Verify Permissions
```bash
getfacl /srv/shared/org
getfacl /srv/shared/org/07-Projects/ProjectAlpha
sudo testparm -s
```
Ensure `getfacl /srv/shared/org/07-Projects/ProjectAlpha` does **not** list `group:team-internal`.
