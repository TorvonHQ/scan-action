# Research: Torvon/Scan Action v1

## CLI behavior (probed with `torvon 0.1.0 (3b64ef3)`, Windows x86_64, 2026-12-08)

The release asset passed `sha256sum -c SHA256SUMS`. The Linux binary was not probed locally; the
end-to-end workflow covers it.

| Question | Observed |
|---|---|
| Report file names | `torvon.cbom.json`, `torvon.sarif` in `--out` |
| SARIF version | 2.1.0, one run |
| `uri` form | Relative to the **scanned folder**, percent-encoded (`java%20dir/RsaExample.java`) |
| Severity | `results[].properties.severity`; `level` is `error` for `high` |
| `fail-on` values | `critical`, `high`, `medium`, `low`, `info`, `none` (default) |
| Exit codes | `0` no gate; `1` gate tripped, reports still written; `2` bad value or path |
| No source files | Exit `0`, stderr `warning: 0 files analyzed` |
| Environment | `TORVON_*` variables **override flags** (`TORVON_FAIL_ON=info` beat `--fail-on none`) |
| Run properties | `findings_left_out`, `incomplete_files`, `skipped_files`, `not_measured` |

## Decisions

### Bash plus jq
- **Decision**: all scripts in Bash; JSON through `jq`.
- **Rationale**: no build step; both are on GitHub-hosted Ubuntu and Windows images.
- **Alternatives**: JavaScript action (needs bundling, drops the composite design); Bash and
  PowerShell pairs (duplicated logic).
- **Note**: strip `\r` from `jq` output on Windows. Self-hosted runners need Bash, `curl`, `jq`,
  and `tar` (on Windows, the zip is extracted with the system `tar.exe`); check them and fail with a clear message.

### CLI isolation
- **Decision**: `scan.sh` unsets every `TORVON_*` variable before calling the CLI.
- **Rationale**: a variable in the user's workflow would silently override the Action inputs.

### CLI version
- **Decision**: a fixed default (updated by pull request, see ADR 0001), overridable with the `version` input, validated as
  `MAJOR.MINOR.PATCH[-pre]` before it is used in a URL.
- **Alternatives**: `latest` (a user's CI would change without any change on their side).

### SARIF paths
- **Decision**: when `path` is not the repository root, prefix each `uri` with the
  percent-encoded path of the scanned folder relative to the workspace. A `path` outside the
  workspace is rejected. CBOM paths are left as the CLI wrote them.

### Upload when allowed
- **Decision**: run `upload-sarif` with `continue-on-error: true` and report its outcome.
- **Rationale**: detecting every blocked case in advance (fork, permission, feature off) is
  unreliable. The summary lists the likely causes; the step log has the real one. This also means
  a transient upload error does not fail the job.

### Annotations
- **Decision**: sort by severity, then file and line. `critical`/`high` → `error`,
  `medium`/`low` → `warning`, `info` → `notice`; at most 10 of each, and the summary says when
  the list is partial.
- **Rationale**: GitHub limits the annotations it displays per step.

### Changed files
- **Decision**: `changed-files.sh` reads the paginated pull request files API with the workflow
  token. The token is passed through the environment and never printed.
- **Alternatives**: `git diff` (the default checkout is shallow and lacks the base commit).
- **Note**: the API caps the list it returns (3000 files); files past it count as unchanged.

### Artifacts
- **Decision**: off by default (`upload-artifacts`), since the reports show where cryptography is used and artifacts of public repositories can be downloaded by others; default name `torvon-reports-<job>-<os>-<random>`; `artifact-name` overrides.

### Testing
- **Decision**: a small Bash runner, no test framework.
- **Alternatives**: bats (another pinned dependency for a handful of scripts).

### Pinned actions
| Action | Version | Commit |
|---|---|---|
| `actions/checkout` (tests only) | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` |
| `github/codeql-action/upload-sarif` | v4.39.5 | `915412ff23e8b7659517e607487dbeae018f2934` |
