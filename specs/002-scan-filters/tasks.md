# Tasks: Scan Filters

## User Story 1 - `exclude` (P1)

- [x] T001 [US1] Add failing `exclude` cases to `tests/scan_test.sh`
- [x] T002 [US1] Build `--exclude=` arguments in `scripts/scan.sh`
- [x] T003 [US1] Add the `exclude` input to `action.yml`

## User Story 2 - `lang` (P2)

- [x] T004 [US2] Add failing `lang` cases to `tests/scan_test.sh`
- [x] T005 [US2] Build the `--lang=` argument in `scripts/scan.sh`
- [x] T006 [US2] Add the `lang` input to `action.yml`

## Polish

- [x] T007 Add end-to-end filter cases to `.github/workflows/test.yml`
- [x] T008 Document both inputs in `README.md`
- [x] T009 Run `tests/run.sh`
- [x] T011 Name `exclude` and `lang` in the "no files analyzed" warning (`scripts/summary.sh`, README)
- [x] T012 Update the branch naming rule in `CONTRIBUTING.md`
- [x] T010 Run the architecture, security and claim reviews and fix every BLOCK or FAIL

## Phase 4: Convergence

- [ ] T013 CRITICAL: Confirm the filter behavior with the real CLI by running the end-to-end job in `.github/workflows/test.yml` on Ubuntu and Windows per Constitution: CLI Contract (partial)
- [X] T014 Add a Windows test in `tests/scan_test.sh` proving that an `exclude` pattern starting with `/` reaches a native program unchanged per FR-007 (partial)
- [X] T015 Add an end-to-end case with `lang: java` that reports no TypeScript finding in `.github/workflows/test.yml` per US2/AC1 (partial)
- [X] T016 Run the `security-reviewer` agent on the rewritten `.github/workflows/test.yml` per plan: Project Structure (partial)
