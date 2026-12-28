<!--
Sync Impact Report
Version change: 1.2.0 → 1.3.0 (MINOR: guidance expanded to cover sub-actions)
Modified principles: I. action.yml Only Orchestrates, IV. End-to-End Test With a Guaranteed
Finding (titles unchanged, scope extended to every action in the repository)
Modified sections: CLI Contract (sub-actions, `torvon scan endpoint`)
Added sections: none
Removed sections: none
Follow-up TODOs: none
-->
# Torvon/Scan Action Constitution

## Core Principles

### I. action.yml Only Orchestrates
Every `action.yml` MUST contain only inputs, outputs, and step calls. Logic MUST live in `scripts/`,
and every script MUST be runnable and testable outside GitHub Actions.

### II. Verified Download
The binary MUST be downloaded over HTTPS from `TorvonHQ/torvon` releases, and its SHA256 MUST be
checked against the `SHA256SUMS` of the same release before it runs. A failed check MUST stop the
Action. Documentation MUST NOT claim this protects against a compromised release: the check only
detects a damaged download.

### III. Linux and Windows Parity
Supported platforms are Linux x86_64 and Windows x86_64. Every behavior MUST work the same on
both. Other platforms MUST fail with a clear message.

### IV. End-to-End Test With a Guaranteed Finding
`.github/workflows/test.yml` MUST run `uses: ./` on Ubuntu and Windows. `testdata/` MUST contain
a case that always produces at least one finding (RSA in Java), and the test MUST fail if there
is none.

Each sub-action MUST also have an end-to-end test on Ubuntu and Windows that runs it from the
checkout and fails if its guaranteed finding is missing. A test of a network command MUST use a
test server on the runner and MUST NOT connect to a public host.

### V. Visible Failures and Least Privilege
CLI exit codes MUST be honored: `0` passed, `1` the `--fail-on` (or `--strict`) gate tripped,
`2` usage or runtime error. Exit `2` MUST NOT be treated as a finding or as success. The Action
MUST request only the permissions it uses, documented in the README, and MUST NOT interpolate
inputs directly into shell code (pass them through environment variables).

### VI. English Documentation for Public Users
This is a public Action that users add to their CI/CD. All documentation MUST be written in
English, including the README, specs, plans, tasks, agent docs, and code comments. User-facing
text (input and output descriptions, log messages, annotations, summaries) MUST also be in
English.

## CLI Contract

- The CLI lives in `TorvonHQ/torvon`; this repo (`TorvonHQ/scan-action`) holds only the Action.
- The root action sits at the repo root (`action.yml`). A sub-action MAY sit in its own folder
  (`<name>/action.yml`). All actions share one version (`v1`), independent of the CLI's
  `vMAJOR.MINOR.PATCH` tags.
- Assets used: `torvon-x86_64-unknown-linux-musl.tar.gz`,
  `torvon-x86_64-pc-windows-msvc.zip`, and `SHA256SUMS`.
- Base commands: `torvon scan repo <PATH> --format ... --out <DIR> --fail-on <level>` (root
  action) and `torvon scan endpoint` (`endpoint/` sub-action).
- Undocumented CLI behavior (for example, how SARIF `uri` values are written) MUST be verified
  against the real binary before it becomes a requirement or code.
- License: Apache-2.0.

## Development Workflow

- Features follow Spec Kit: specify → plan → tasks → implement.
- Agents MUST NOT commit, push, tag, or release without an explicit request from the user.
- A change that breaks inputs, outputs, or default behavior MUST ship as a new major (`v2`).

### Commits

- Every commit and PR title MUST follow Conventional Commits: `<type>(<scope>): <description>`.
- Types: `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `build`, `ci`, `chore`, `revert`.
  `feat` and `fix` are only for behavior a user of the Action can see. Scope is optional.
- The description is imperative, lowercase, without a trailing period, 72 characters or fewer.
- Breaking changes MUST be marked with `!` and a `BREAKING CHANGE:` footer.
- One change per commit.

### End-of-Spec Reviews

- A spec MUST NOT be reported as done until these agents in `.claude/agents/` have reviewed it:
  `architecture-reviewer`, `security-reviewer`, and `claim-checker`.
- Every BLOCK or FAIL MUST be fixed and re-reviewed. Remaining WARNs MUST be reported to the user.

## Governance

This constitution takes precedence over other practices in the repo. Amendments are made through
`/speckit-constitution` with semantic versioning (MAJOR removes or redefines a principle, MINOR
adds one, PATCH clarifies). Plans and reviews MUST check compliance with these principles.

**Version**: 1.3.0 | **Ratified**: 2026-12-08 | **Last Amended**: 2026-12-28
