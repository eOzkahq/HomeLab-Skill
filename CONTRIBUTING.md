# Contributing to HomeLab-Skill

Thank you for your interest in contributing to **HomeLab-Skill**. Every improvement to scripts, cross-OS guides, GPU workflows, and security checks helps make homelabbing easier and safer.

## Getting Started

1. **Pick an Issue:** Browse open issues (especially [`good first issue`](https://github.com/eozkahq/HomeLab-Skill/labels/good%20first%20issue) and [`help wanted`](https://github.com/eozkahq/HomeLab-Skill/labels/help%20wanted)).
2. **Comment to Claim:** Leave a short comment on the issue before opening your PR so maintainers can assign the issue to you (GitHub only permits assigning users who have commented on the issue or are repository collaborators).
3. **Fork & Branch:** Fork the repository and create a descriptive feature branch from `main` (for example, `feat/dry-run-flag`, `fix/acl-check`, `docs/windows-mount`).

## Pull Request Guidelines

- **Link the Issue:** Reference the issue in your PR description using `Closes #<issue-number>`.
- **Follow the PR Template:** Complete the checklist in [`.github/PULL_REQUEST_TEMPLATE.md`](./.github/PULL_REQUEST_TEMPLATE.md).
- **Keep Changes Focused:** One logical change per PR makes reviews fast and clean.
- **Branch Protection:** `main` is protected; all changes must go through a Pull Request.

## Local Verification

Before opening a PR, run the checks relevant to your changes:

```bash
# Lint shell scripts
shellcheck scripts/*.sh

# Validate Jupyter notebooks as JSON
python3 -m json.tool examples/*.ipynb > /dev/null

# Validate SKILL.md frontmatter and relative links (when check-skill.py is present)
python3 scripts/check-skill.py SKILL.md
```

## Security & Privacy Rules

- **No Private Data:** Never commit real Tailscale IPs, hostnames, organization names, usernames, SSH keys, Samba passwords, or Tailscale auth keys (`tskey-auth-...`).
- **Use Generic Placeholders:** Stick to `NAS-NODE`, `ORG-SHARED`, `team-internal`, `proj-alpha`, `/srv/shared/org`, and RFC 6598 example IPs (`100.64.0.10`).
- **Least Privilege:** Any new server scripts or workflows should follow least-privilege defaults (`nologin` shells, `127.0.0.1` bindings behind Tailscale Serve, `permissions: contents: read` in GitHub Actions).

## AI Disclosure

AI coding assistants are welcome as tools, provided you:
1. Review, understand, and locally verify all generated code or documentation before opening a PR.
2. Note the AI assistance briefly in the **AI Disclosure** section of the PR template.

## Questions & Ideas

- Setup or usage questions: [Q&A Discussions](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/q-a)
- Proposals or homelab setups: [Ideas](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/ideas) / [Show and tell](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/show-and-tell)
