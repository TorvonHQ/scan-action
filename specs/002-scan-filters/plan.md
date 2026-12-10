# Implementation Plan: Scan Filters (`exclude` and `lang`)

**Branch**: `feature/002` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

## Summary

Add the inputs `exclude` and `lang`. `action.yml` passes them to `scripts/scan.sh` as environment
variables, and the script turns them into CLI arguments held in a Bash array.

## Technical Context

**Language/Version**: Bash, composite GitHub Action

**Primary Dependencies**: Torvon CLI 0.1.1 (`--exclude <GLOB>`, repeatable; `--lang <LANGS>`)

**Storage**: N/A

**Testing**: `tests/run.sh` with a stub CLI; `.github/workflows/test.yml` end to end

**Target Platform**: Linux x86_64 and Windows x86_64 runners

**Constraints**: input values are data only; no new dependency

## Constitution Check

| Principle | Status |
|---|---|
| I. action.yml only orchestrates | Pass: parsing lives in `scan.sh` |
| II. Verified download | Not affected |
| III. Linux and Windows parity | Pass: CRLF stripped; Git Bash path conversion disabled for `--exclude`; end-to-end cases added for both runners, not yet run |
| IV. End-to-end test with a finding | Pass: existing case kept, filter cases added |
| V. Visible failures, least privilege | Pass: CLI exit 2 stays an error; values go through environment variables; no new permission |
| VI. English | Pass |
| CLI contract: verify undocumented behavior with the binary | Both options are documented by the CLI. Their behavior was read in the `v0.1.1` source; the binary was not run locally, so CI is the first real run |

## Project Structure

```text
action.yml                    # two inputs, two env entries on the Scan step
scripts/scan.sh               # builds the filter arguments
scripts/summary.sh            # the "no files analyzed" warning names the filters
CONTRIBUTING.md               # branch naming
tests/scan_test.sh            # argument cases with the stub CLI
.github/workflows/test.yml    # end-to-end filter cases
README.md                     # inputs table and example
```

**Structure Decision**: no new files outside `specs/`.

## Design

- `exclude`: read line by line, drop `\r`, trim, skip blank lines, add `--exclude=<pattern>`. The
  `=` form keeps a pattern that starts with `-` from being read as an option.
- `lang`: remove all whitespace; if anything is left, add `--lang=<value>`. The CLI validates it.
- `MSYS2_ARG_CONV_EXCL='--exclude='` on the CLI call stops Git Bash from rewriting a pattern as a
  Windows path. Other arguments are still converted.

See [research.md](research.md) for the reasons.
