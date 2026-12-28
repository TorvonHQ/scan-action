# Tasks: Scanner 0.2.0 and Endpoint Scan Action

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md),
[data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md)

**Tests**: included (constitution principles I and IV, FR-023). Write each test before its script
change and see it fail.

**Rules for every task**: English only; scripts start with `set -euo pipefail`, source
`scripts/lib/output.sh`, report errors with `die` and follow
[contracts/scripts.md](./contracts/scripts.md); no `${{ }}` inside shell code; strip `\r` from
`jq` output; no value from a server or line from the targets file is ever printed. Do not commit
or push unless the user asks.

## Phase 1: Setup

- [X] T001 Verify the scanner 0.2.0 binary before writing code (constitution, CLI Contract). Download it with `scripts/install.sh` (set `TORVON_ACTION_VERSION=0.2.0`, `RUNNER_OS`, `RUNNER_ARCH`, a fresh `RUNNER_TEMP` and `GITHUB_OUTPUT`). Start `openssl s_server` on 127.0.0.1 with `-groups X25519` and a test certificate. Run `scan endpoint --targets=<file> --format=cbom,json,text,html --out=<dir> --fail-on=high -q` from Git Bash with `MSYS2_ARG_CONV_EXCL='*'`. Check the four file names, the JSON shape, `kx-classical-only`, exit codes 0, 1 (`--strict` with a closed port) and 2, the `validation.result` values with and without `--ca-file`, and that no other output is printed. Also run a local TLS server that answers the `HEAD` request with a 302 to a second local listener, and confirm that the listener gets no connection (FR-019). Record the results, and any difference from the design, in `specs/003-cli-0-2-endpoint-scan/research.md`
- [X] T002 Create `tests/fixtures/endpoint-mixed.json` from the T001 report, edited to hold two measured targets, one not measured, one of each severity including `informational`, and `validation.result` values `valid`, `invalid` and `not-run`; `tests/fixtures/endpoint-none-measured.json`; and `tests/fixtures/endpoint-hostile.json` with `::error::`, `%0A`, line breaks and Markdown in `endpoint`, `subject` and one `ruleId`. Add `tests/fixtures/*.json text eol=lf` to `.gitattributes`

## Phase 2: Foundational

No separate tasks: `scripts/install.sh`, `scripts/artifact-name.sh`, `scripts/gate.sh` and
`scripts/lib/` already exist.

## Phase 3: User Story 6 - Repository scan with 0.2.0 (P1)

**Goal**: the root action runs 0.2.0 and documents Terraform. Independent of the other stories.

**Independent Test**: `uses: ./` with `lang: terraform` reports a finding in a `.tf` file, and
the existing root cases pass.

- [X] T003 [US6] Run `bash .github/scripts/set-cli-version.sh 0.2.0` from the repository root; it updates `action.yml`, `README.md` and `specs/001-scan-action-v1/contracts/action.md`
- [X] T004 [US6] Add `terraform` to the `lang` description in `action.yml` and to the `lang` row in `specs/001-scan-action-v1/contracts/action.md`
- [X] T005 [P] [US6] In `.github/workflows/test.yml`, job `action`: create a folder with `main.tf` holding `resource "aws_acm_certificate" "rsa" { key_algorithm = "RSA_2048" }` (on separate lines), run `uses: ./` with that `path`, `lang: terraform` and `upload-sarif: "false"`, assert `findings` is 1 or more and the SARIF uri ends with `main.tf`, then remove the folder so that the clean-checkout check still passes
- [X] T006 [P] [US6] In `README.md`: add `terraform` to the `lang` section and row and to "What is analyzed"; say that 0.2.0 changes CBOM asset names and classes and that its new rules can add findings that trip `fail-on`; say that the `info` output is `0` because the SARIF report leaves informational findings out

**Checkpoint**: `bash tests/run.sh` passes.

## Phase 4: User Story 1 - Check my endpoints (P1)

**Goal**: `endpoint/action.yml` scans a targets file and writes counts.

**Independent Test**: run the sub-action against a test server and read the summary and outputs.

- [X] T007 [P] [US1] Write `tests/endpoint-inputs_test.sh`: `ENDPOINT_TARGETS` empty, missing, a folder, outside `GITHUB_WORKSPACE` (also through a link), only blank and `#` lines; a valid file gives output `targets` with its resolved native path; `ENDPOINT_VERSION` below `0.1.3` or malformed fails and names `0.1.3`; no line of the file appears in any message
- [X] T008 [US1] Implement `scripts/endpoint-inputs.sh` for `ENDPOINT_TARGETS` and `ENDPOINT_VERSION`: resolve with `realpath` against the resolved workspace, require a regular file with a line that is not blank or a comment (handle BOM and CRLF), compare versions with `sort -V`, write output `targets` with `native_path`
- [X] T009 [P] [US1] Write `tests/endpoint-scan_test.sh` with a stub CLI: exact arguments (`scan endpoint --targets=... --format=cbom,json,text,html --out=... --fail-on=none -q`), `TORVON_*` unset, exit 0 and 1 recorded, exit 2 and other fail, missing report fails, stub output holding `::error::` and a host name never appears, two runs use different folders
- [X] T010 [US1] Implement `scripts/endpoint-scan.sh`: unset every `TORVON_*`, new `mktemp -d` under `RUNNER_TEMP`, run the CLI with `MSYS2_ARG_CONV_EXCL='*'` and native paths, send stdout and stderr to a file that is never printed, write outputs `exit-code`, `cbom-file` (`torvon.cbom.json`), `json-file` (`torvon.findings.json`), `text-file` (`torvon-report.txt`), `html-file` (`torvon-report.html`)
- [X] T011 [P] [US1] Write `tests/endpoint-summary_test.sh` with the T002 fixtures: every count output; `informational` counted as `info`; findings per rule id; the number of chains not valid; the hostile fixture leaves no server value in the summary or in `GITHUB_OUTPUT`; with none measured the summary says "nothing was measured" and never "no findings"; with no finding it does not call anything safe
- [X] T012 [US1] Implement `scripts/endpoint-summary.sh`: read `JSON_FILE` with `jq` (`measured` = `status` is `ok`; chains not valid = `validation.result` is `invalid`), write the summary with fixed text, rule ids matching `^[A-Za-z0-9._-]+$` (others shown as `unknown`) and numbers only, and outputs `findings`, `critical`, `high`, `medium`, `low`, `info`, `targets-total`, `targets-measured`
- [X] T013 [US1] Create `endpoint/action.yml` with `name: Torvon/Scan Endpoint`, description and branding; inputs `targets` (required) and `version` (default `"0.2.0"`, written as in `action.yml`); the outputs of [contracts/action.md](./contracts/action.md); steps `endpoint-inputs.sh`, `install.sh`, `endpoint-scan.sh`, `endpoint-summary.sh`, each as `bash "$GITHUB_ACTION_PATH/../scripts/<name>.sh"` with values in `env:`
- [X] T014 [US1] Extend `tests/set-cli-version_test.sh` to copy `endpoint/action.yml` and assert both defaults change (also when only one is behind), then extend `.github/scripts/set-cli-version.sh` to read and update each action file on its own; `README.md` rows are already replaced by pattern (FR-026)
- [X] T015 [US1] Add job `endpoint` (Ubuntu and Windows, `contents: read`, `actions: read`) to `.github/workflows/test.yml`: create a test certificate under `RUNNER_TEMP` (on Windows set `MSYS_NO_PATHCONV=1` for `-subj`), start `openssl s_server -accept 127.0.0.1:8443 -groups X25519 -www` in the background and wait for the port, write a targets file in the workspace with `127.0.0.1:8443 sni=localhost`, run `uses: ./endpoint`, assert `targets-total` 1, `targets-measured` 1, `findings` 1 or more, the same target listed twice counts once, and the four report files exist

**Checkpoint**: `bash tests/run.sh` passes and the sub-action counts a finding.

## Phase 5: User Story 2 - Fail the job on what matters (P2)

**Goal**: `fail-on`, `strict`, and failure when nothing was measured. Needs US1.

**Independent Test**: the test server with `fail-on: high` fails after the outputs are set.

- [X] T016 [P] [US2] Extend `tests/gate_test.sh`: `SCAN_MEASURED=0` fails with exit code 0 or 1 and says no target was measured; `SCAN_STRICT=true` with exit 1 names `strict` and `fail-on`; both unset keeps today's behavior. Extend `tests/endpoint-inputs_test.sh` (bad `fail-on`, `strict` not `true` or `false`) and `tests/endpoint-scan_test.sh` (`--strict` only when `true`, chosen `--fail-on`)
- [X] T017 [US2] Extend `scripts/gate.sh` with optional `SCAN_STRICT` and `SCAN_MEASURED`, without changing its behavior when they are unset
- [X] T018 [US2] Add `fail-on` and `strict` validation to `scripts/endpoint-inputs.sh` and `--strict` to `scripts/endpoint-scan.sh`
- [X] T019 [US2] Add inputs `fail-on` (default `none`) and `strict` (default `"false"`) to `endpoint/action.yml`, pass them on, and add the last step `gate.sh` with `SCAN_EXIT_CODE`, `SCAN_FAIL_ON`, `SCAN_STRICT` and `SCAN_MEASURED` (from the summary step)
- [X] T020 [US2] Add cases to job `endpoint` in `.github/workflows/test.yml` (`continue-on-error`, assert `outcome`): `fail-on: high` fails with `findings` set; only `127.0.0.1:1` fails with `targets-measured` 0; server plus `127.0.0.1:1` succeeds; the same with `strict: true` fails; an invalid `fail-on` fails

## Phase 6: User Story 3 - Private CA (P2)

**Goal**: `ca-file`, `timeout`, `concurrency`. Needs US1.

**Independent Test**: a server signed by a test CA, with and without `ca-file`.

- [X] T021 [P] [US3] Extend `tests/endpoint-inputs_test.sh`: `ca-file` missing, folder or outside the workspace; `timeout` accepts `500ms`, `5s`, `2m`, `1440m` and rejects `5`, `0s`, `2h`, `1.5s`, `1441m`; `concurrency` rejects `0`, `-1`, `a`. Extend `tests/endpoint-scan_test.sh`: `--ca-file=`, `--timeout=`, `--concurrency=` only when set
- [X] T022 [US3] Implement those validations in `scripts/endpoint-inputs.sh` (output `ca-file`) and the three options in `scripts/endpoint-scan.sh`
- [X] T023 [US3] Add inputs `ca-file`, `timeout`, `concurrency` to `endpoint/action.yml`; the `ca-file` description says it replaces the system trust store
- [X] T024 [US3] In job `endpoint` of `.github/workflows/test.yml`: create a test CA and a server certificate with `subjectAltName=DNS:localhost`, start a second `s_server` on 127.0.0.1:8444, run with and without `ca-file`, and check with `jq` on `json-file` that `.targets[0].validation.result` is `valid` with it and `invalid` without it, and that both runs measure the target; add a case where `timeout: "5"` fails

## Phase 7: User Story 4 - Keep the reports (P3)

**Goal**: opt-in artifact with retention. Needs US1.

**Independent Test**: `upload-artifacts: true` with `retention-days` gives one artifact with four files.

- [X] T025 [US4] Confirm the range and the empty-value behavior of `retention-days` in the documentation of `actions/upload-artifact` at the pinned version, and record it in `specs/003-cli-0-2-endpoint-scan/research.md`
- [X] T026 [US4] Extend `tests/endpoint-inputs_test.sh`, then `scripts/endpoint-inputs.sh`: `upload-artifacts` only `true` or `false`; `retention-days` empty or a whole number in the confirmed range
- [X] T027 [US4] In `endpoint/action.yml` add `upload-artifacts` (default `"false"`), `artifact-name`, `retention-days`; a step `artifact-name.sh` right after `endpoint-inputs.sh`, before the download; an `actions/upload-artifact` step with the commit SHA used in `action.yml`, after the summary and before the gate, with the four files and `if-no-files-found: error`
- [X] T028 [US4] In job `endpoint` of `.github/workflows/test.yml`: run with `upload-artifacts: true` and `retention-days: 1`, run with defaults and an `artifact-name` that must not exist, and check the artifact list with `gh api` as job `action` does

## Phase 8: User Story 5 - Several environments (P3)

**Goal**: several steps in one job stay apart. Needs US4.

**Independent Test**: three steps with distinct names give three outputs and artifacts.

- [X] T029 [US5] In job `endpoint` of `.github/workflows/test.yml`: three steps with different targets files and artifact names (include the matrix OS in each name); assert distinct `json-file` paths and three artifacts; a fourth step that reuses a name fails (SC-006)

## Phase 9: Polish

- [X] T030 Add the endpoint action section to `README.md` (FR-020 to FR-025, FR-015): contents link; scheduled workflow under 20 lines; self-hosted runner with a private CA; matrix of environments; inputs table with a `` | `version` | `0.2.0` | `` row; outputs; when the step fails; targets file format with `sni=`; `ca-file` replaces the system store, and `SSL_CERT_FILE`/`SSL_CERT_DIR` too; only hosts you may connect to; reports name hosts, addresses and certificates; public artifacts; pinning; safe triggers, never untrusted pull requests; no mirror; `jq` and the other tools on self-hosted runners; no claims about regulation or that a run proves safety
- [X] T031 [P] Add "values from a scanned server reaching the log or summary" to the vulnerability examples in `SECURITY.md`, and point "Current plan" in `CLAUDE.md` to `specs/003-cli-0-2-endpoint-scan/plan.md`
- [X] T032 Run `bash tests/run.sh`, `shellcheck scripts/*.sh scripts/lib/*.sh tests/*.sh .github/scripts/*.sh` and the checks in `specs/003-cli-0-2-endpoint-scan/quickstart.md`; confirm the root inputs and outputs in `action.yml` did not change (FR-018)
- [X] T033 Run the `architecture-reviewer`, `security-reviewer` and `claim-checker` agents; fix every BLOCK or FAIL, review again, and report the remaining WARNs
- [ ] T034 Ask the user before committing or pushing. One pull request with two commits: `fix: update torvon cli to 0.2.0, which renames CBOM assets` (T003 to T006) and `feat: add endpoint scan action` (the rest). Merge it with Rebase and merge, not squash. After the push, both end-to-end jobs must pass on Ubuntu and Windows

## Dependencies

```text
T001 → T002 → US1 → US2
                 ├→ US3
                 └→ US4 → US5
US6 (independent; T014 needs T013 and T003)
All → Polish
```

US2, US3 and US4 are independent in behavior but edit the same files
(`endpoint/action.yml`, `scripts/endpoint-inputs.sh`, `test.yml`): do them one at a time.

## Parallel Opportunities

- US6: T005 with T006.
- US1: the three tests T007, T009 and T011.
- US6 can run alongside US1, except for `README.md` and `test.yml`.

## Implementation Strategy

First US6, small and useful alone. Then US1 and US2 together: the MVP of the endpoint action,
because without US2 a run that measured nothing still passes. Then US3, US4 and US5. Everything
ships in one pull request.
