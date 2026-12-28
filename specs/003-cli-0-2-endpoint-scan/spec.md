# Feature Specification: Scanner 0.2.0 and Endpoint Scan Action

**Feature Branch**: `feature/003`

**Created**: 2026-12-20

**Status**: Draft

**Input**: User description: "Offer `torvon scan endpoint` in the Action too, so a workflow can
check the TLS endpoints its owner operates. A separate sub-action in the same repository. It must
work with internal endpoints, private CAs, several environments and controlled runners."

**Added on 2026-12-28**: the scanner is at 0.2.0. This spec also covers what the root action needs
for it, in the same pull request.

## Clarifications

### Session 2026-12-28

- Q: Does the action need both `targets-file` and `targets`? → A: No. One input, `targets`, with
  the meaning of the scanner's `--targets`: the path of a targets file. Targets are not written in
  the workflow.
- Q: Must the step fail when the scanner cannot measure the targets? → A: It fails when no
  target is measured. When only some are not measured it succeeds, unless `strict` is `true`.
- Q: What is the name of the output with the number of targets? → A: `targets-total`, next to
  `targets-measured`.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Check my endpoints on a schedule (Priority: P1)

A user operates some TLS endpoints and lists them in a file in their repository. A scheduled
workflow scans them and writes the counts to the job
summary, so they see a change without installing anything.

**Why this priority**: It is the feature. The other stories build on the same run.

**Independent Test**: Run the sub-action against a test server on the runner and read the job
summary and outputs.

**Acceptance Scenarios**:

1. **Given** a targets file with one reachable endpoint, **When** the step runs, **Then** the job
   summary shows the number of targets, how many were measured and the findings per severity, and
   the step succeeds.
2. **Given** a targets file with the same target twice, **When** the step runs, **Then** it is
   scanned once.
3. **Given** a line with `sni=NAME`, **When** the step runs, **Then** that name is sent to the
   server.
4. **Given** a target that cannot be reached and another that is measured, **When** the step runs
   with default inputs, **Then** the summary counts the first as not measured and the step
   succeeds.
5. **Given** the summary of any run, **When** it is read, **Then** it holds no host name, address
   or certificate value.

---

### User Story 2 - Fail the job on what matters (Priority: P2)

A user wants the workflow to fail when an endpoint has a finding of some severity, or when a
target was not measured.

**Why this priority**: A scheduled run that always succeeds is easy to ignore.

**Independent Test**: Run against a test server that accepts no ML-KEM group with `fail-on: high`.

**Acceptance Scenarios**:

1. **Given** a finding at or above `fail-on`, **When** the step runs, **Then** it writes the
   summary, outputs and requested artifacts first and then fails.
2. **Given** `strict: true` and a target that was not measured, **When** the step runs, **Then**
   it fails and the message says that `strict` can be the cause.
3. **Given** a usage or runtime error of the scanner, **When** the step runs, **Then** it fails
   with a message that reports an error, not a finding.
4. **Given** no target was measured, **When** the step runs, **Then** it fails after all reporting,
   whatever `strict` and `fail-on` are.

---

### User Story 3 - Check internal endpoints with a private CA (Priority: P2)

A user in a company runs the workflow on a self-hosted runner inside the network and scans
endpoints whose certificates come from a corporate CA kept in the repository.

**Why this priority**: Without it, unless the runner's trust store already holds the CA, the chain
of an internal target is reported as not valid, so a real chain problem cannot be told apart.

**Independent Test**: Run against a test server whose certificate is signed by a test CA, once
with the CA file and once without, and compare the summaries.

**Acceptance Scenarios**:

1. **Given** `ca-file` pointing to a file in the workspace, **When** the step runs, **Then** the
   chains of the targets signed by that CA validate.
2. **Given** no `ca-file`, **When** the same targets run, **Then** they are still measured, and the
   summary counts their chains as not valid.
3. **Given** `timeout` and `concurrency`, **When** the step runs, **Then** the scanner runs with
   them; a `timeout` that is not a duration (a whole number and a unit, such as `500ms`, `5s` or
   `2m`) or a `concurrency` below 1 fails the step before any connection.
4. **Given** `ca-file`, **When** a target signed by a public CA is scanned, **Then** the
   documentation has already said that `ca-file` replaces the system trust store, so such a target
   is not expected to validate.

---

### User Story 4 - Keep the reports under my retention rules (Priority: P3)

A user wants the CBOM and a readable page of a run, to compare later or to send to whoever runs
the servers, and to keep them only as long as the company policy allows.

**Why this priority**: The summary only has counts.

**Independent Test**: Run with `upload-artifacts: true` and `retention-days` and open the artifact.

**Acceptance Scenarios**:

1. **Given** default inputs, **When** the step runs, **Then** nothing is uploaded.
2. **Given** `upload-artifacts: true`, **When** the step runs, **Then** one artifact holds the
   `cbom`, `json`, `text` and `html` reports.
3. **Given** `retention-days`, **When** the artifact is uploaded, **Then** it expires after that
   many days; without it, the repository default applies.
4. **Given** a later step in the same job, **When** it reads the report outputs, **Then** it gets
   the paths of the four files whether or not they were uploaded.

---

### User Story 5 - Several environments in one workflow (Priority: P3)

A user scans production, staging and partner endpoints from separate files, in a matrix or in
several steps of one job, and tells the results apart.

**Why this priority**: Targets are often kept per environment, with one result for each.

**Independent Test**: Run the sub-action twice in one job with different files and artifact names.

**Acceptance Scenarios**:

1. **Given** two steps with different `targets` and `artifact-name`, **When** the job runs,
   **Then** each step has its own outputs, report files and artifact.
2. **Given** two steps with the same `artifact-name`, **When** the second one uploads, **Then** the
   step fails and says that the name is taken.

---

### User Story 6 - Scan my repository with scanner 0.2.0 (Priority: P1)

A user of the root action gets scanner 0.2.0 without editing the workflow, including its Terraform
scanning.

**Why this priority**: 0.2.0 is the current release, and both actions should run it.

**Independent Test**: Run the root action on a folder with a Terraform file, with and without
`lang: terraform`.

**Acceptance Scenarios**:

1. **Given** default inputs, **When** the root action runs, **Then** it downloads and runs 0.2.0.
2. **Given** `lang: terraform` and a certificate resource with an RSA key, **When** the step runs,
   **Then** it reports a finding in that file.
3. **Given** a workflow that worked with the previous default, **When** it runs with 0.2.0,
   **Then** the inputs and outputs are the same.

---

### Edge Cases

- `targets` is not given: the step fails and names the input.
- The targets file is missing, is a folder or resolves outside the workspace: the step fails and
  names the input. The same holds for `ca-file`.
- There is no target at all, or only comments or blank lines: the step fails; a run that checked
  nothing is not a success.
- A line cannot be read: the scanner counts it as an invalid target, named by its line number in
  the file; its text is not repeated by the Action.
- Every target is unreachable: the summary says that nothing was measured, never that nothing was
  found, and the step fails.
- `version` names a release without `scan endpoint` or without the four formats: the step fails
  and says which version is required.
- `TORVON_*` variables set by the workflow do not override the inputs.
- Values sent by a server, such as a certificate subject, do not reach the log, the summary or an
  annotation through the Action, so they cannot issue workflow commands.
- The targets file is in the repository: the documentation says that everyone who can read the
  repository sees the hosts, and not to put credentials in it.
- A pull request changes the targets, or the workflow: the runner connects to the hosts written
  there. The documentation says not to run this on untrusted pull requests, above all on
  self-hosted runners, and shows a trigger that avoids it.
- The runner cannot reach a target because of the network: the target is not measured; the Action
  does not retry or change the network.

## Requirements *(mandatory)*

### Functional Requirements

**Inputs and run**

- **FR-001**: The repository MUST offer a second action, used as
  `TorvonHQ/scan-action/endpoint@v1`, that runs `torvon scan endpoint`.
- **FR-002**: It MUST require the input `targets`, the path of a targets file inside the
  workspace, in the format the scanner reads with `--targets`, including `sni=NAME`. It MUST NOT
  accept targets written in the workflow.
- **FR-003**: It MUST offer `fail-on` (default `none`), `strict` (default `false`, only `true` or
  `false`), `version`, `upload-artifacts` (default `false`) and `artifact-name`, with the meaning
  they have in the root action where both have them.
- **FR-004**: It MUST offer `ca-file` (a path inside the workspace), `timeout` (a duration: a
  whole number and a unit) and `concurrency` (a whole number of at least 1), passed to the scanner
  when set. When unset, the scanner defaults apply. The documentation MUST say that `ca-file`
  replaces the system trust store.
- **FR-005**: It MUST offer `retention-days` for the uploaded artifact, a whole number accepted by
  the artifact service.
- **FR-006**: It MUST download and verify the scanner as the root action does, on Linux x86_64 and
  Windows x86_64, and fail clearly elsewhere.
- **FR-007**: One run of the scanner MUST produce all reports, so that they describe the same
  connections.
- **FR-008**: Every input MUST be validated before the first connection, and an invalid one MUST
  fail the step with a message that names it.

**Results**

- **FR-009**: The counts MUST be computed from the `json` report of the run, by a script of the
  action that behaves the same on Linux and Windows and needs no tool the runner may lack. The job
  summary MUST show the number of targets, measured and not measured, and the
  findings per severity and per rule id, and the number of targets whose certificate chain did
  not validate. It MUST hold only fixed text, rule ids and numbers.
- **FR-010**: The action MUST NOT print report contents to the log, and MUST NOT write
  annotations.
- **FR-011**: It MUST set the outputs `findings`, `critical`, `high`, `medium`, `low`, `info`,
  `targets-total`, `targets-measured`, `cbom-file`, `json-file`, `text-file` and `html-file`.
- **FR-012**: Reports MUST be uploaded only when `upload-artifacts` is `true`.
- **FR-013**: Exit code 1 of the scanner MUST fail the step after all reporting. A run with no
  target measured MUST fail it too, after all reporting, with a message that says so. Exit code 2 MUST
  fail it as an error and MUST NOT be counted as a finding.
- **FR-014**: Two steps in one job MUST NOT overwrite each other's report files or outputs.

**Safety and compatibility**

- **FR-015**: The action MUST need no permission beyond `contents: read` for the checkout, and
  MUST NOT use the workflow token.
- **FR-016**: Besides the targets, its steps MUST contact only GitHub, to download the scanner and
  to upload artifacts.
- **FR-017**: Inputs MUST reach scripts through environment variables, and no value may be read as
  an extra option of the scanner.
- **FR-018**: The inputs and outputs of the root action MUST NOT change. Its behavior changes only
  as FR-026 to FR-028 say.
- **FR-019**: The action MUST connect only to the targets it was given. It MUST NOT discover,
  expand or follow hosts.

**Documentation and tests**

- **FR-020**: The documentation MUST give a scheduled workflow example, a self-hosted runner
  example with a private CA, a multi-environment example, the inputs and outputs, and say that only
  hosts the user is allowed to connect to may be listed, that the reports name hosts, addresses and
  certificates, and that other people can download artifacts of a public repository.
- **FR-021**: It MUST document how to pin the action to a commit and the scanner to a version, and
  which workflow triggers are safe on a self-hosted runner.
- **FR-022**: It MUST NOT state regulatory requirements, deadlines, fines or quantum timelines,
  nor that a run without findings shows an endpoint is safe.
- **FR-023**: An end-to-end test on Ubuntu and Windows MUST use a test server on the runner that
  always produces at least one finding, a second one signed by a test CA, and no public host.
- **FR-024**: The scanner has no way to suppress a rule or a target, so the action offers none. The
  documentation MUST say that `fail-on` is the only gate on findings, and when targets not measured
  fail the step.
- **FR-025**: The action MUST download the scanner only from the official release, verified as the
  root action does. A mirror or a user-supplied download address is not offered, so that
  verification is never weakened. The documentation MUST say so for runners without internet
  access.

**Root action and scanner 0.2.0**

- **FR-026**: The default `version` of both actions MUST be 0.2.0, and the daily update MUST keep
  both defaults current.
- **FR-027**: The input description and the documentation of `lang` MUST include `terraform`, and
  the documentation MUST list Terraform in what is analyzed.
- **FR-028**: The documentation and the release notes MUST say that 0.2.0 changes the names and
  classes of CBOM assets, and that its new rules can add findings that trip `fail-on`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user gets a first result by adding a targets file and one workflow of fewer than
  20 lines.
- **SC-002**: The counts in the summary and outputs equal those of the `json` report of the same
  run.
- **SC-003**: No summary, log line written by the action or annotation holds a value from a server.
- **SC-004**: Every existing test of the root action passes, and a new one finds the Terraform
  case.
- **SC-005**: With a private CA, the chains of 100% of the test targets signed by it validate when
  `ca-file` is set, and the summary counts them as not valid when it is not.
- **SC-006**: Three steps in one job with distinct names produce three sets of outputs and three
  artifacts, with no overwritten file.
- **SC-007**: Every invalid input of the list in FR-008 fails in under 5 seconds, before any
  connection is opened.

## Assumptions

- `scan endpoint`, with the `cbom`, `json`, `text` and `html` reports, is in scanner releases
  from v0.1.3, the lowest `version` this action accepts. The default `version` is 0.2.0, the
  current release, for this action and for the root action. The `html` format works but is hidden
  from the scanner's help.
- The exact line format of the targets (host and port, URL or other) is the one the scanner reads;
  the plan fixes it from the scanner's documentation and the docs show an example file.
- The scanner sorts the targets of the file and removes repeats. It accepts at most 10,000 targets
  per run.
- There is no code scanning upload: the command writes no SARIF, and a host has no file or line.
- This is an addition, so it ships in `v1`.
- Only Linux x86_64 and Windows x86_64 are supported, as in the root action. macOS and ARM runners
  are out of scope for now.
- Out of scope: an internal mirror of the scanner download; pull request comments; issues opened on findings; comparing a run with an earlier
  one; `--no-http-probe`, `--summary` and `--sni` as inputs; network setup, proxies and retries.
