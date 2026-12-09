# scan-action

Public composite GitHub Action that runs the `torvon` CLI (repo `TorvonHQ/torvon`) in users'
CI/CD. Intended usage: `uses: TorvonHQ/scan-action@v1`.

Project rules: `.specify/memory/constitution.md` (read before planning or implementing).
Workflow: `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-implement`.

All docs, code comments, and user-facing messages are written in English.
Do not commit, push, tag, or release without an explicit request.
Commits and PR titles follow Conventional Commits (`<type>(<scope>): <description>`).

At the end of every spec, run the `architecture-reviewer`, `security-reviewer`, and
`claim-checker` agents (`.claude/agents/`). Fix every BLOCK or FAIL before reporting it done.

## Current plan

Layout, design rules, and step order: `specs/001-scan-action-v1/plan.md`.
