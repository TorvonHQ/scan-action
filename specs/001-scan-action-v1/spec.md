# Feature Specification: Torvon/Scan Action v1

**Feature Branch**: `001-scan-action-v1`

**Created**: 2026-12-08

**Status**: Draft

**Input**: User description: "Install the Torvon CLI and verify it, scan the repository, produce a
CBOM and SARIF, upload SARIF to the Security tab when the repository allows it, annotate pull
request lines with the most severe findings first, write a job summary with counts per severity,
keep CBOM and SARIF as artifacts, and fail only if the user sets `fail-on`."

## Clarifications

### Session 2026-12-08

- Q: On a pull request, which findings are annotated first? → A: Findings in files changed by the
  pull request, then all others, each group from most to least severe.
- Q: Are the CBOM and SARIF stored as workflow artifacts? → A: Only on request. Storing is off
  by default and `upload-artifacts: true` turns it on.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - First scan without breaking the build (Priority: P1)

A developer adds the Action to a workflow with no configuration. The repository is scanned, the
job succeeds even though findings exist, and the job summary shows how many there are per severity.

**Why this priority**: This is the smallest useful version of the Action. An older repository can
hold many legitimate RSA uses, and a failing build on the first run could discourage teams from
keeping the Action.

**Independent Test**: Run the Action with no inputs on a repository containing one RSA use; the
job passes and the summary shows at least one finding.

**Acceptance Scenarios**:

1. **Given** a repository with findings and no inputs set, **When** the Action runs, **Then** the
   job succeeds and the summary lists counts per severity.
2. **Given** a repository with no findings, **When** the Action runs, **Then** the job succeeds
   and the summary says no findings were reported, without calling the repository secure.
3. **Given** a downloaded CLI that does not match its published checksum, **When** the Action
   runs, **Then** it fails before running the CLI and says why.

---

### User Story 2 - See findings where the code is (Priority: P2)

A reviewer sees findings annotated on the lines of a pull request, and a security owner sees them
in the repository's Security tab.

**Why this priority**: Counts say how much; annotations say where, which is what gets acted on.

**Independent Test**: Open a pull request that touches a file with a finding; the line is
annotated, and on a repository with code scanning the finding appears in the Security tab.

**Acceptance Scenarios**:

1. **Given** findings in changed and unchanged files, **When** the Action runs on a pull request,
   **Then** findings in changed files are annotated first, then the others, each group from most
   to least severe.
2. **Given** a repository that allows code scanning uploads, **When** the Action runs, **Then**
   the findings appear in the Security tab.
3. **Given** a repository or run that does not allow the upload (feature unavailable, missing
   permission, pull request from a fork), **When** the Action runs, **Then** the job does not fail
   for that reason and the summary says the upload was skipped and lists likely causes, and the log has the reason.
4. **Given** a scan of a subfolder, **When** findings are shown, **Then** annotations and Security
   tab entries point to the correct files relative to the repository root.

---

### User Story 3 - Keep the reports (Priority: P3)

A team downloads the CBOM and SARIF from the workflow run to archive or feed other tools.

**Why this priority**: Useful for inventory, but not needed to see findings.

**Independent Test**: After a run, download the artifacts and confirm both reports are present.

**Acceptance Scenarios**:

1. **Given** a completed scan with `upload-artifacts: true`, **When** the run finishes, **Then**
   the CBOM and SARIF are available as workflow artifacts. With default settings, no artifact is
   stored.
2. **Given** the Action runs more than once in the same workflow run (for example a matrix),
   **When** each run stores its reports, **Then** none fails or overwrites another.

---

### User Story 4 - Enforce a policy (Priority: P4)

A team that is ready to enforce sets `fail-on` to a severity, and the job fails when a finding is
at or above it.

**Why this priority**: Opt-in; most useful after the team has seen its findings.

**Independent Test**: Set `fail-on` to a level matched by the test finding; the job fails and the
summary, annotations, upload, and artifacts are still produced.

**Acceptance Scenarios**:

1. **Given** `fail-on` set and a finding at or above it, **When** the Action runs, **Then** all
   reporting completes first and the job then fails.
2. **Given** `fail-on` set and only findings below it, **When** the Action runs, **Then** the job
   succeeds.
3. **Given** an invalid `fail-on` value, **When** the Action runs, **Then** the job fails with an
   error that is clearly a configuration error, not a finding.

### Edge Cases

- The scan itself errors (bad path, I/O error, internal failure): the job fails regardless of
  `fail-on`, and no "no findings" summary is shown.
- More findings exist than GitHub displays as annotations: they are taken in the order of FR-005,
  and the summary states that the annotation list is partial.
- A run on a push or schedule (no pull request): the scan, summary, upload, and artifacts still work.
- File names or finding text contain characters that could be read as workflow commands or
  markup: they are shown as plain text.
- An unsupported platform (macOS, ARM64): the job fails with a clear message.
- The CLI download is unavailable or the requested CLI version does not exist: the job fails with
  a clear message.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Action MUST obtain the Torvon CLI from the official CLI releases and verify it
  against the published SHA256 checksum before running it.
- **FR-002**: The Action MUST scan the repository, or a user-chosen subfolder, and produce a CBOM
  and a SARIF report.
- **FR-003**: The Action MUST upload the SARIF to code scanning when the repository and run allow
  it, and MUST NOT fail the job when they do not; it MUST report that the upload was skipped.
- **FR-004**: Users MUST be able to turn the upload off.
- **FR-005**: The Action MUST annotate finding locations. On a pull request, findings in changed
  files MUST come first; within each group, order is from most to least severe. Outside a pull
  request, or when the list of changed files cannot be read, all findings are ordered by severity,
  the job does not fail for that reason, and the log says so.
- **FR-006**: The Action MUST write a job summary with the number of findings per severity.
- **FR-007**: The Action MUST NOT store workflow artifacts by default, and users MUST be able to
  turn on storing the CBOM and SARIF.
- **FR-008**: By default the Action MUST NOT fail because of findings.
- **FR-009**: When `fail-on` is set, the Action MUST fail if a finding is at or above that level,
  after the summary, annotations, upload, and artifacts are done.
- **FR-010**: Configuration, download, verification, and scan errors MUST fail the job and be
  distinguishable from a failure caused by findings.
- **FR-011**: The Action MUST work the same on Linux x86_64 and Windows x86_64 runners.
- **FR-012**: The Action MUST NOT modify the scanned files.
- **FR-013**: The documentation MUST cover usage, inputs, outputs, required permissions, and how
  `fail-on` differs from code scanning's own pull request check, in English.

### Out of Scope

- A pull request comment.
- Failing only on findings that are new compared with a baseline.
- macOS and ARM64 runners.

### Key Entities

- **Finding**: a cryptographic use reported by the CLI, with severity and location.
- **CBOM**: the inventory of cryptographic assets produced by the scan.
- **SARIF report**: the findings in the format used by code scanning and annotations.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user gets a first successful scan by adding one step after checkout, with no
  inputs.
- **SC-002**: With default settings, no run fails because of findings.
- **SC-003**: The test repository case produces at least one finding on both supported systems in
  100% of runs.
- **SC-004**: From the finished run, a user can see the count per severity without opening logs or
  downloading files.

## Assumptions

- The workflow checks out the repository before using the Action.
- Each Action release uses a fixed default CLI version for reproducible runs; users can choose
  another version.
- Severity levels and accepted `fail-on` values are those of the CLI.
- GitHub limits how many annotations it displays per step and per job.
- `fail-on` considers all findings in the scanned folder, not only new ones. Blocking only new
  alerts is available through code scanning's own check.
- The supported runners are GitHub-hosted or equivalent, with network access to GitHub.
