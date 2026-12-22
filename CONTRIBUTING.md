# Contributing to HomeLab-Skill

Thanks for helping. This page covers how to pick up work, run local checks, and what a pull request needs before it can be merged.

## Picking up an issue

- Comment on the issue first and wait to be assigned before you start.
- One assigned issue per person at a time.
- An assigned issue with no activity for 2 weeks may be reassigned.

## Before you start

- Search open issues and pull requests first; someone may already be working on it.
- If two pull requests fix the same thing, the earlier one gets priority.
- Open an issue to discuss first before changing core behavior, permission models, or dependencies.

## Getting the code

1. Fork the repository on GitHub, then clone your fork:

   ```bash
   git clone https://github.com/<your-username>/HomeLab-Skill.git
   cd HomeLab-Skill
   ```

2. Add the original repository as `upstream`:

   ```bash
   git remote add upstream https://github.com/eozkahq/HomeLab-Skill.git
   ```

3. Create a branch from an up-to-date `main`:

   ```bash
   git checkout main
   git pull upstream main
   git checkout -b <your-branch-name>
   ```

## Setup and checks

Run the same checks CI runs before opening your pull request:

```bash
# Lint all shell scripts
shellcheck scripts/*.sh

# Validate Jupyter notebooks as JSON
for nb in examples/*.ipynb; do python3 -m json.tool "$nb" > /dev/null; done

# Validate SKILL.md frontmatter and relative Markdown links
python3 scripts/check-skill.py SKILL.md
```

ShellCheck and metadata/link validation must pass.

## Pull requests

- Keep each pull request small and focused: one issue per pull request.
- Bug fixes and new CLI flags should include verification steps or tests covering the change.
- Use a conventional title, e.g. `fix(acl): preserve project isolation on setup-nas-node.sh re-run`, `feat(cli): ...`, or `docs: ...`.
- Put `Closes #N` or `Fixes #N` in the description so the issue closes when the pull request is merged.
- Complete the checklist in [`.github/PULL_REQUEST_TEMPLATE.md`](./.github/PULL_REQUEST_TEMPLATE.md).

## Security, privacy, and AI disclosure

- **No private data:** Never commit real Tailscale IPs, hostnames, organization names, usernames, SSH keys, Samba passwords, or Tailscale auth keys (`tskey-auth-...`).
- **Generic placeholders only:** Use `NAS-NODE`, `ORG-SHARED`, `team-internal`, `proj-alpha`, `/srv/shared/org`, and RFC 6598 example IPs (`100.64.0.10`).
- **Least privilege:** New server scripts and workflows must use least-privilege defaults (`nologin` shells, `127.0.0.1` bindings behind Tailscale Serve, `permissions: contents: read` in GitHub Actions).
- **AI disclosure:** AI coding assistants are welcome when you review, understand, and locally verify all changes and note the AI assistance in the PR template.

## CI, bot checks, and review

- CI for first-time contributors needs a maintainer to approve it, so it may take a little time to run.
- Once a pull request is opened, **eOzka Bot** (`eozka-bot[bot]`) runs automated PR and CLA checks. You can request an on-demand bot review with `/review` or `@eozka-bot review`.
- When a maintainer is waiting for you to reply or push, the `waiting on author` label is added. After 14 days with no reply or push, a reminder is posted; after 30 days, the issue or pull request is closed. Replying or pushing stops the clock, and closed items can be reopened when you pick them up again.

## Community

- Setup or troubleshooting questions: [Q&A Discussions](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/q-a)
- Proposals or homelab setups: [Ideas](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/ideas) and [Show and tell](https://github.com/eozkahq/HomeLab-Skill/discussions/categories/show-and-tell)
