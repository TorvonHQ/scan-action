# Implementation Plan: Scanner 0.2.0 and Endpoint Scan Action

**Branch**: `feature/003` | **Date**: 2026-12-28 | **Spec**: [spec.md](spec.md)

**Status**: Ready for `/speckit-tasks`.

## Summary

Move the root action to scanner 0.2.0 (see "Root action and scanner 0.2.0").

Add the sub-action `endpoint/action.yml`, which runs `torvon scan endpoint` once, counts the
findings from its `json` report, writes a summary with fixed text, rule ids and numbers only, and
optionally uploads the four reports. It reuses the root action's download, artifact naming and
gate scripts.

## Technical Context

**Language/Version**: Bash, composite GitHub Action

**Primary Dependencies**: Torvon CLI 0.2.0 (`scan endpoint` exists from 0.1.3); `jq`, `curl`, `sha256sum`, `tar`, `grep` (already required by `install.sh`);
`actions/upload-artifact` at the commit the root action pins

**Storage**: report files in a new folder under `RUNNER_TEMP` for each step

**Testing**: `tests/run.sh` with a stub CLI; `.github/workflows/test.yml` end to end against
`openssl s_server` on the runner

**Target Platform**: Linux x86_64 and Windows x86_64 runners

**Project Type**: GitHub Action

**Performance Goals**: an invalid input fails in under 5 seconds (SC-007)

**Constraints**: no value from a server in the log or summary; no workflow token; no network
access besides the targets and GitHub

**Scale/Scope**: up to 10,000 targets per run (scanner limit)

## Constitution Check

Checked against version 1.3.0, amended before this plan as the spec requires.

| Principle | Status |
|---|---|
| I. action.yml only orchestrates | Pass: validation, scan and summary are scripts |
| II. Verified download | Pass: `install.sh` is reused unchanged |
| III. Linux and Windows parity | Pass by design; argument passing on Git Bash still to be run |
| IV. End-to-end test with a finding | Pass by design: a test server with no ML-KEM group gives `kx-classical-only` |
| V. Visible failures, least privilege | Pass: exit 2 is an error, inputs go through environment variables, `contents: read` only |
| VI. English | Pass |
| CLI contract: verify undocumented behavior with the binary | Pass: run with the 0.2.0 binary on Windows (research.md); Linux runs in CI |

The post-design check gives the same result.

## Project Structure

### Documentation (this feature)

```text
specs/003-cli-0-2-endpoint-scan/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── action.md
│   └── scripts.md
└── tasks.md          # later, by /speckit-tasks
```

### Source Code (repository root)

```text
endpoint/action.yml               # new: inputs, outputs, step calls
scripts/endpoint-inputs.sh        # new: validates every input
scripts/endpoint-scan.sh          # new: runs the CLI once
scripts/endpoint-summary.sh       # new: counts, job summary, count outputs
action.yml                        # root: version default, lang description
scripts/install.sh                # reused
scripts/artifact-name.sh          # reused
scripts/gate.sh                   # extended: names strict, fails when nothing was measured
tests/endpoint-inputs_test.sh     # new
tests/endpoint-scan_test.sh       # new
tests/endpoint-summary_test.sh    # new
tests/gate_test.sh                # cases added
tests/fixtures/endpoint-*.json    # new: taken from a real report
.github/workflows/test.yml        # new job for the sub-action
.github/scripts/set-cli-version.sh # also updates the sub-action default
specs/001-scan-action-v1/contracts/action.md  # default and lang values
tests/set-cli-version_test.sh     # cases for both actions
README.md, SECURITY.md            # documentation (FR-020 to FR-025); SECURITY.md if it needs it
```

**Structure Decision**: one `scripts/` folder for both actions. The sub-action calls
`"$GITHUB_ACTION_PATH/../scripts/..."`; GitHub downloads the whole repository for a sub-action.

## Root action and scanner 0.2.0

Same pull request as the sub-action.

| File | Change |
|---|---|
| `action.yml` | default `version` 0.2.0; `terraform` in the `lang` description |
| `README.md` | `version` default, `lang` values, Terraform in "What is analyzed", note on CBOM names and new findings; say that the `info` output is `0` because the SARIF report leaves informational findings out |
| `specs/001-scan-action-v1/contracts/action.md` | default and `lang` values |
| `.github/scripts/set-cli-version.sh` | updates both actions and their documentation tables |
| `.github/workflows/test.yml` | a `lang: terraform` case on a generated `.tf` file with `key_algorithm = "RSA_2048"` |

No root script changes. With `--format cbom,sarif --out`, 0.2.0 prints no text report, still
writes `warning: 0 files analyzed`, and keeps the SARIF properties the scripts read.

Release: one pull request with two commits, merged with **Rebase and merge** instead of the usual
squash, so that each commit holds one change (constitution) and both reach the changelog:

1. `fix: update torvon cli to 0.2.0, which renames CBOM assets` (the root action; FR-028)
2. `feat: add endpoint scan action`

It stays in `v1`: no input or output of the root action changes, and CLI updates already ship as
`fix:` (ADR 0001). The risk that new rules or Terraform scanning trip `fail-on` is documented
(FR-028). If the daily workflow opens its own update pull request first, close it.

## Design

Step order in `endpoint/action.yml`:

1. `endpoint-inputs.sh`: validate every input, before any download or connection.
2. `artifact-name.sh`, so that a bad name also fails before the download
3. `install.sh`
4. `endpoint-scan.sh`
5. `endpoint-summary.sh`
6. `actions/upload-artifact`, only when `upload-artifacts` is `true`
7. `gate.sh`

Rules:

- The validation step checks the `version` minimum, so an old release fails with the required
  version in the message.
- `targets` and `ca-file` are resolved with `realpath` and must be regular files inside the
  workspace.
- The targets file must have a line that is not blank or a comment. Its lines are never printed and
  never become command line arguments.
- The CLI call is `scan endpoint --targets=<file> --format=cbom,json,text,html --out=<dir>
  --fail-on=<level> -q`, plus `--strict`, `--timeout=`, `--concurrency=` and `--ca-file=` when set.
- The scan output is discarded and never printed, on success or failure. An error message names
  the exit code only.
- `TORVON_*` variables are unset before the CLI runs.
- Git Bash argument rewriting is turned off for the CLI call; file paths are converted with
  `cygpath` first.
- The summary counts the targets whose `validation.result` is `invalid`.
- The summary takes only numbers and rule ids from the report. A rule id outside
  `[A-Za-z0-9._-]` is replaced by a fixed word.
- Zero measured targets gives "nothing was measured", never "no findings".
- `gate.sh` also fails when `SCAN_MEASURED` is `0`. With `SCAN_STRICT` and `SCAN_MEASURED` unset
  it behaves as today, so the root action does not change.

## Complexity Tracking

No violations.
