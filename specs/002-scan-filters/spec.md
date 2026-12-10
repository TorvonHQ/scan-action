# Feature Specification: Scan Filters (`exclude` and `lang`)

**Feature Branch**: `feature/002`

**Created**: 2026-12-10

**Status**: Draft

**Input**: User description: "Add two optional inputs to the scan Action: `exclude` (glob patterns, one per line, each passed to the CLI as `--exclude`) and `lang` (restrict the scan to some languages, passed as `--lang`). Create a new git branch for this feature."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Leave paths out of the scan (Priority: P1)

A user scans a large repository and most findings come from test code, such as keys and
certificates used only as test data. They list the paths to leave out, and the next run reports
only what is outside them.

**Why this priority**: Findings from test folders can make production findings harder to see.

**Independent Test**: Scan a folder that has one finding in production code and one in a test
folder, with the test folder excluded. Only the production finding is reported.

**Acceptance Scenarios**:

1. **Given** findings inside and outside `test` folders, **When** the user sets `exclude` to
   `**/test/**`, **Then** the reports, counts, annotations, summary and `fail-on` result cover
   only the files outside those folders.
2. **Given** several patterns, one per line, **When** the scan runs, **Then** a path matching any
   of them is left out.
3. **Given** `exclude` is not set, **When** the scan runs, **Then** the result is the same as
   before this feature.

---

### User Story 2 - Scan only some languages (Priority: P2)

A user with a repository in several languages wants the results for only some of them, for
example because each team owns one language.

**Why this priority**: It narrows noise too, but `exclude` can already cover many of these cases.

**Independent Test**: Scan a folder with findings in two languages, restricted to one. Only that
language's findings are reported.

**Acceptance Scenarios**:

1. **Given** findings in Java and TypeScript files, **When** the user sets `lang` to `java`,
   **Then** no finding from a TypeScript source file is reported.
2. **Given** the same files, **When** the user sets `lang` to `java,ts`, **Then** findings from
   both are reported.
3. **Given** a value that is not a supported language, **When** the scan runs, **Then** the step
   fails and the log names the rejected value.

---

### Edge Cases

- Blank lines and leading or trailing spaces in `exclude` are ignored, including Windows line
  endings. A value with only blank lines behaves as unset.
- A comma is part of a pattern, not a separator, because patterns such as `**/{test,tests}/**`
  use it.
- A pattern that starts with `-` is treated as a pattern, never as another CLI option.
- A pattern with `*`, spaces, quotes or shell characters reaches the scanner exactly as written,
  on Linux and on Windows. Nothing in it is expanded or executed.
- An invalid pattern fails the step and the log names it.
- Patterns are relative to the folder set in `path`, not to the repository root.
- When the filters leave no file to analyze, the existing "no files analyzed" notice appears.
- Spaces around the commas in `lang` are accepted.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Action MUST offer an optional input `exclude`, empty by default, that accepts
  one glob pattern per line.
- **FR-002**: Paths matching any `exclude` pattern MUST be left out of the scan, in addition to
  the folders the scanner already skips by default.
- **FR-003**: The Action MUST offer an optional input `lang`, empty by default, that accepts a
  comma-separated list of languages. Empty means all supported languages.
- **FR-004**: With both inputs empty, behavior MUST be unchanged.
- **FR-005**: Values of both inputs MUST be treated as data only: no shell expansion, no command
  execution, and no way to add other options to the scan.
- **FR-006**: An invalid pattern or language MUST fail the step with a message that identifies
  the rejected value. It MUST NOT be reported as findings or as success.
- **FR-007**: Both inputs MUST behave the same on Linux and Windows.
- **FR-008**: The README MUST document both inputs: the format, the supported languages, that
  patterns are relative to `path`, and an example that excludes test folders.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can remove all findings from test folders by adding one input to their
  existing workflow, with no extra step.
- **SC-002**: A workflow that sets neither input produces the same findings as before.
- **SC-003**: The same filter values give the same findings on both supported platforms.
- **SC-004**: Every rejected value can be identified from the run log alone.

## Assumptions

- The default CLI version (0.1.1) supports both options; its source was checked.
- The scanner decides which languages are valid, so the Action keeps no copy of the list that
  could drift when the `version` input changes. Today they are `java`, `csharp`, `ts` and `js`.
- Adding optional inputs is compatible with `v1`.
- Other scanner options (`strict`, file limits and so on) are out of scope.
