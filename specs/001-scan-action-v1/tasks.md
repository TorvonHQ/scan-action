# Tasks: Torvon/Scan Action v1

**Input**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md),
[data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md)

**Tests**: included (constitution principles I and IV). Write each test before its script and see
it fail.

**Rules for every task**: English only; scripts start with `set -euo pipefail` and follow
[contracts/scripts.md](./contracts/scripts.md); no `${{ }}` inside shell code; strip `\r` from
`jq` output. Do not commit unless the user asks.

## Phase 1: Setup

- [X] T001 Create `.gitattributes` forcing LF for `*.sh`, `*.yml`, and `tests/fixtures/*` (CRLF breaks Bash on Windows runners) and `.gitignore` for local scan output
- [X] T002 [P] Add the Apache-2.0 text in `LICENSE`
- [X] T003 [P] Create `testdata/java/RsaExample.java` calling `KeyPairGenerator.getInstance("RSA")`
- [X] T004 [P] Create `tests/run.sh` that runs every `tests/*_test.sh` and exits non-zero if any fails, with small assert functions in `tests/assert.sh`

## Phase 2: Foundational

- [X] T005 [P] Create SARIF fixtures in `tests/fixtures/`: mixed severities, no findings, a result without `region`, a percent-encoded uri, hostile uri and message (`::`, `%0A`, tabs, markup), and more than 10 findings of one level
- [X] T006 Write `tests/findings_test.sh`, then implement `scripts/lib/findings.sh` (SARIF to the normalized, sorted list in data-model.md; the severity to annotation level map and the cap of 10 per level live here)
- [X] T007 [P] Write `tests/escape_test.sh`, then implement `scripts/lib/escape.sh` (workflow command escaping: `%`, CR, LF, and also `:` and `,` in properties)
- [X] T008 [P] Write `tests/platform_test.sh`, then implement `scripts/lib/platform.sh` (`RUNNER_OS` + `RUNNER_ARCH` to asset name and binary name; only Linux X64 and Windows X64, otherwise a clear error)

**Checkpoint**: `bash tests/run.sh` passes.

## Phase 3: User Story 1 - First scan without breaking the build (P1) MVP

**Goal**: install, verify, scan, summarize; job passes with findings.

**Independent Test**: `uses: ./` with `path: testdata` passes on both systems and the summary counts at least one finding.

- [X] T009 [US1] Write `tests/install_test.sh` with a stub `curl` on `PATH`: success, checksum mismatch (nothing extracted or run), missing asset line, invalid version string, download failure, missing required tool
- [X] T010 [US1] Implement `scripts/install.sh`: check required tools, validate `TORVON_ACTION_VERSION`, download asset and `SHA256SUMS` from `https://github.com/TorvonHQ/torvon/releases/download/v<version>/` with `curl --proto '=https' --tlsv1.2 -fsSL`, verify, extract only the binary into `RUNNER_TEMP`, write output `bin`
- [X] T011 [US1] Write `tests/scan_test.sh` with a stub CLI: exit 0, 1, 2 and other; `TORVON_*` unset; `path` outside the workspace or missing; "0 files analyzed" warning
- [X] T012 [US1] Implement `scripts/scan.sh`: resolve `SCAN_PATH` inside `GITHUB_WORKSPACE` (links resolved, Windows path form normalized), unset every `TORVON_*`, run `scan repo <path> --format cbom,sarif --out <fresh dir in RUNNER_TEMP> --fail-on "${SCAN_FAIL_ON:-none}"`, write outputs `exit-code`, `sarif-file`, `cbom-file`, `prefix`, `no-files-analyzed`
- [X] T013 [US1] Write `tests/summary_test.sh`, then implement `scripts/summary.sh`: counts per severity and count outputs; "no findings reported" without calling anything secure; warnings for zero files analyzed, `findings_left_out`, `incomplete_files`; partial annotation list notice; upload outcome (`success`, `failure` with likely causes, `skipped` because turned off, nothing when empty)
- [X] T014 [US1] Create `action.yml` with inputs `path` and `version` (default `0.1.0`), the count and file outputs, and the install, scan, and summary steps using `shell: bash` and `env:`
- [X] T015 [US1] Create `.github/workflows/test.yml`: ShellCheck (Ubuntu) and `bash tests/run.sh` (both), a call with no inputs, a clean `git status` after the scans, then `uses: ./` with `path: testdata` on `ubuntu-latest` and `windows-latest`, failing if `findings` is 0; `permissions: contents: read`; actions pinned by the SHAs in research.md

**Checkpoint**: MVP.

## Phase 4: User Story 2 - See findings where the code is (P2)

**Goal**: annotations (changed files first) and code scanning upload.

**Independent Test**: a pull request shows the changed file's annotation first and the finding appears in the Security tab; from a fork the job still passes.

- [X] T016 [P] [US2] Write `tests/fix-paths_test.sh`, then implement `scripts/fix-paths.sh` (prefix each `artifactLocation.uri` with the percent-encoded `PATH_PREFIX`; no change for the repository root)
- [X] T017 [P] [US2] Write `tests/changed-files_test.sh` with a stub `curl` (pagination, not a pull request, 403, token never printed), then implement `scripts/changed-files.sh`
- [X] T018 [US2] Write `tests/annotate_test.sh` (severity order, changed files first, no list available and a log line saying so, level map, caps, hostile text escaped), then implement `scripts/annotate.sh`
- [X] T019 [US2] Add to `action.yml`: inputs `upload-sarif` and `category`, output `sarif-uploaded`, and in plan order the fix-paths, `upload-sarif` (pinned, `continue-on-error: true`), changed-files (`GH_TOKEN: ${{ github.token }}`), and annotate steps; pass the upload outcome to summary
- [X] T020 [US2] Extend `.github/workflows/test.yml`: grant `security-events: write` and `pull-requests: read` to the end-to-end job, and assert SARIF uris start with `testdata/`

## Phase 5: User Story 3 - Keep the reports (P3)

**Goal**: CBOM and SARIF stored as artifacts, with an off switch.

**Independent Test**: two calls in one job store two artifacts; `upload-artifacts: false` stores none.

- [X] T021 [US3] In `scripts/scan.sh` and `tests/scan_test.sh`, add output `artifact-name`: `SCAN_ARTIFACT_NAME` when set, otherwise `torvon-reports-<job>-<os>-<random>`; reject line breaks and characters artifact names do not allow; update `contracts/scripts.md`
- [X] T022 [US3] Add inputs `upload-artifacts` and `artifact-name` and the pinned `actions/upload-artifact` step to `action.yml`
- [X] T023 [US3] Add the two-calls and `upload-artifacts: false` cases to `.github/workflows/test.yml`

## Phase 6: User Story 4 - Enforce a policy (P4)

**Goal**: opt-in failure after all reporting.

**Independent Test**: `fail-on: high` fails the step with reports present; `fail-on: nope` fails as a configuration error.

- [X] T024 [US4] Write `tests/gate_test.sh`, then implement `scripts/gate.sh` (fail with a message naming the `fail-on` level when `SCAN_EXIT_CODE` is 1)
- [X] T025 [US4] In `scripts/scan.sh` and `tests/scan_test.sh`, reject a `SCAN_FAIL_ON` outside `critical|high|medium|low|info|none` with a configuration error
- [X] T026 [US4] Add input `fail-on` (default `none`) and the gate step, last, to `action.yml`
- [X] T027 [US4] Add the `fail-on: high` and `fail-on: nope` cases to `.github/workflows/test.yml` using `continue-on-error` and asserting each step's outcome

## Phase 7: Polish

- [X] T028 Write `README.md`: usage, inputs, outputs, permissions (and `actions: read` for private repositories), supported platforms and languages (Java, C#, TypeScript, JavaScript), `fail-on` versus the code scanning pull request check, what the checksum does and does not protect, that CBOM paths are relative to the scanned folder, and that artifacts of public repositories can be downloaded by others
- [X] T029 Run every local command in `specs/001-scan-action-v1/quickstart.md` and fix failures
- [X] T030 Run the `architecture-reviewer`, `security-reviewer`, and `claim-checker` agents; fix every BLOCK or FAIL, re-review, and report remaining WARNs to the user

## Dependencies

- Setup → Foundational → US1. US2, US3, and US4 each depend only on US1.
- US2, US3, and US4 all edit `action.yml` and `test.yml`, so do them one after another.
- The end-to-end cases and the manual checks in quickstart.md need the repository on GitHub, which
  needs the user's approval to push.

## Parallel Opportunities

- Setup: T002, T003, T004.
- Foundational: T007 and T008, alongside T005 then T006.
- US2: T016 and T017.

## Implementation Strategy

Deliver US1 first and validate it, then add US2, US3, and US4 in order, then polish.
