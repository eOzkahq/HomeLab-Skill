# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :--- |
| `main` | Yes |

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities.

Report vulnerabilities privately through GitHub Security Advisories:
- https://github.com/eOzkahq/HomeLab-Skill/security/advisories/new

### Response Targets
- **Acknowledgement:** Within 48 hours of report submission.
- **Triage & Assessment:** Within 5 business days.
- **Coordinated Fix & Advisory:** Patched and released before public disclosure.

## Security Boundaries & In-Scope Threats

`eOzkahq/HomeLab-Skill` provisions Ubuntu Samba/Tailscale NAS nodes, POSIX ACL isolation, cross-OS drive mounts (`mount-windows.ps1`, `mount-macos.sh`), and cloud GPU bridges. The following threat classes are explicitly in scope:

1. **Privilege Escalation & ACL Bypass:** Flaws in `setup-nas-node.sh`, `create-project.sh`, or `add-smb-user.sh` that weaken POSIX ACL project isolation or grant unintended root/Samba access.
2. **Command & Path Injection:** Unsanitized project names, usernames, or mount paths passed into shell or PowerShell scripts.
3. **Credential & Key Exposure:** Hardcoded or logged Samba credentials, Tailscale auth keys, or SSH keys in scripts, examples, or cloud GPU bridging workflows.
4. **Network & Share Exposure:** Misconfigurations that expose Samba shares outside the intended Tailscale/LAN boundary.
