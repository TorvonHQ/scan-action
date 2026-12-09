# Implementation Plan: Torvon/Scan Action v1

**Branch**: `001-scan-action-v1` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

## Summary

A composite GitHub Action that installs a fixed Torvon CLI version, checked against the release's SHA256SUMS, runs one scan,
and hands the result to independent reporters (code scanning upload, annotations, job summary,
artifacts) before an opt-in gate decides the job result. Decisions and probe results are in
[research.md](./research.md).

## Technical Context

**Language/Version**: Bash (the runner's `bash` on both systems) and `jq`

**Primary Dependencies**: Torvon CLI (fixed default version in `action.yml`), `actions/upload-artifact`,
`github/codeql-action/upload-sarif`, both pinned by commit SHA

**Storage**: Files under `RUNNER_TEMP`; nothing is written into the scanned folder

**Testing**: Plain Bash test scripts over fixtures, ShellCheck, and `uses: ./` end to end

**Target Platform**: Linux x86_64 and Windows x86_64 runners

**Project Type**: Composite GitHub Action

**Performance Goals**: None beyond the CLI's own scan time

**Constraints**: No build step, no runtime to install, no `${{ }}` inside shell code

**Scale/Scope**: One scan per Action call; repeatable across jobs and matrices

## Design Rules (SOLID applied to scripts)

- **Single responsibility**: one script per job; `action.yml` only wires them.
- **Open/closed**: a new reporter (for example a PR comment) is a new script plus one step.
  A new platform is one new row in `scripts/lib/platform.sh`.
- **Interface segregation**: each script reads only the environment variables listed for it in
  [contracts/scripts.md](./contracts/scripts.md).
- **Dependency inversion**: reporters depend on the normalized finding list in
  [data-model.md](./data-model.md), produced by `scripts/lib/findings.sh`, not on raw SARIF.
- **Liskov substitution**: not applicable; there is no type hierarchy.
- **No speculative layers**: no plugin system, no configuration file, no input without a use case.

## Constitution Check

| Principle | Before research | After design |
|---|---|---|
| I. `action.yml` only orchestrates | Pass | Pass |
| II. Verified download | Pass | Pass: `install.sh` checks before extracting |
| III. Linux and Windows parity | Pass | Pass: one code path for both |
| IV. Guaranteed finding test | Pass | Pass: probe gave 1 high finding |
| V. Visible failures, least privilege | Pass | Pass: exit 2 stops; gate runs last |
| VI. English documentation | Pass | Pass |
| CLI contract: verify undocumented behavior | Open | Pass: see research.md |

No violations.

## Project Structure

```text
specs/001-scan-action-v1/
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/action.md        # public inputs, outputs, permissions
├── contracts/scripts.md       # internal script interfaces
└── tasks.md                   # created by /speckit-tasks

action.yml
scripts/
├── install.sh                 # download, verify, extract (both systems)
├── artifact-name.sh           # choose the artifact name
├── scan.sh                    # run the CLI, record its exit code
├── fix-paths.sh               # make SARIF paths relative to the repository root
├── changed-files.sh           # list the files changed by the pull request
├── annotate.sh                # findings -> workflow annotations
├── summary.sh                 # findings -> job summary
├── gate.sh                    # fail the job when the CLI gate tripped
└── lib/
    ├── platform.sh            # runner OS/arch -> release asset
    ├── output.sh              # errors, step outputs, native paths
    ├── findings.sh            # SARIF -> normalized, sorted findings
    └── escape.sh              # escaping for workflow commands
tests/
├── run.sh, assert.sh
├── *_test.sh                  # one per script
└── fixtures/                  # SARIF samples
testdata/java/RsaExample.java
.github/workflows/test.yml
README.md, LICENSE
```

**Structure Decision**: A single `install.sh` replaces the earlier `install.sh` + `install.ps1`
pair. Both runners provide Bash, so two installers would duplicate the verification logic.

## Step Order in `action.yml`

1. `install.sh`
2. `artifact-name.sh`, then `scan.sh` (exit `2` stops here; exit `1` is recorded and the run continues)
3. `fix-paths.sh`
4. Upload SARIF (`continue-on-error`, skipped when `upload-sarif` is `false`)
5. `changed-files.sh`
6. `annotate.sh`
7. `summary.sh` (includes the upload outcome)
8. Upload artifacts (skipped when `upload-artifacts` is `false`)
9. `gate.sh`

## Complexity Tracking

None.
