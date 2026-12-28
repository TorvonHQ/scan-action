# scan-action

Public composite GitHub Action that runs the `torvon` CLI (repo `TorvonHQ/torvon`) in users'
CI/CD. Intended usage: `uses: TorvonHQ/scan-action@v1`.

Project rules: `.specify/memory/constitution.md` (read before planning or implementing).
Workflow: `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-implement`.

All docs, code comments, and user-facing messages are written in English.
**NEVER commit or push without asking the user for permission first.** The same applies to tags
and releases. Permission covers only the action that was asked about, not later ones.
Commits and PR titles follow Conventional Commits (`<type>(<scope>): <description>`).
Before tagging, releasing, or making a breaking change, read
`docs/adr/0001-versioning-and-releases.md`.

At the end of every spec, run the `architecture-reviewer`, `security-reviewer`, and
`claim-checker` agents (`.claude/agents/`). Fix every BLOCK or FAIL before reporting it done.

## Current plan

Layout, design rules, and step order: `specs/003-cli-0-2-endpoint-scan/plan.md`.
