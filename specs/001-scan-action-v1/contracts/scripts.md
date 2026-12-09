# Contract: script interfaces

Every script takes its input from environment variables, writes step outputs to
`$GITHUB_OUTPUT`, uses `set -euo pipefail`, and runs outside GitHub Actions when those variables
are set by hand.

| Script | Reads | Writes | Exit |
|---|---|---|---|
| `install.sh` | `TORVON_ACTION_VERSION`, `RUNNER_OS`, `RUNNER_ARCH`, `RUNNER_TEMP` | `bin` | non-zero on unsupported platform, download or checksum failure |
| `artifact-name.sh` | `REPORT_ARTIFACT_NAME`, `GITHUB_JOB`, `RUNNER_OS` | `name` | `2` on a disallowed character |
| `scan.sh` | `SCAN_BIN`, `SCAN_PATH`, `SCAN_FAIL_ON`, `GITHUB_WORKSPACE`, `RUNNER_TEMP` | `exit-code`, `sarif-file`, `cbom-file`, `prefix`, `no-files-analyzed` | `0` for CLI exit 0 or 1; `2` otherwise |
| `fix-paths.sh` | `SARIF_FILE`, `PATH_PREFIX` | rewrites `SARIF_FILE` | non-zero on invalid SARIF |
| `changed-files.sh` | `GH_TOKEN`, `GITHUB_API_URL`, `GITHUB_REPOSITORY`, `GITHUB_EVENT_PATH`, `RUNNER_TEMP` | `list` (file with one path per line; empty outside a pull request or on failure) | `0` |
| `annotate.sh` | `SARIF_FILE`, `CHANGED_FILES` (optional) | annotations on stdout | `0` |
| `summary.sh` | `SARIF_FILE`, `UPLOAD_OUTCOME`, `NO_FILES_ANALYZED`, `GITHUB_STEP_SUMMARY` | summary, count outputs | `0` |
| `gate.sh` | `SCAN_EXIT_CODE`, `SCAN_FAIL_ON` | error message | `1` when the gate tripped |

`TORVON_ACTION_VERSION` and the `SCAN_*` names avoid the CLI's own `TORVON_*` variables, which
`scan.sh` unsets.
