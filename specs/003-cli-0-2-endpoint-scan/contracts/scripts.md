# Contract: scripts

All scripts read environment variables, write to `GITHUB_OUTPUT`, use `die` from
`lib/output.sh`, and run outside GitHub Actions.

| Script | Reads | Writes |
|---|---|---|
| `endpoint-inputs.sh` | `ENDPOINT_TARGETS`, `ENDPOINT_CA_FILE`, `ENDPOINT_FAIL_ON`, `ENDPOINT_STRICT`, `ENDPOINT_TIMEOUT`, `ENDPOINT_CONCURRENCY`, `ENDPOINT_VERSION`, `ENDPOINT_UPLOAD`, `ENDPOINT_RETENTION_DAYS`, `RUNNER_OS`, `RUNNER_ARCH` | `targets`, `ca-file` (resolved paths; `ca-file` may be empty) |
| `endpoint-scan.sh` | `SCAN_BIN`, `SCAN_TARGETS`, `SCAN_CA_FILE`, `SCAN_FAIL_ON`, `SCAN_STRICT`, `SCAN_TIMEOUT`, `SCAN_CONCURRENCY` | `exit-code`, `cbom-file`, `json-file`, `text-file`, `html-file` |
| `endpoint-summary.sh` | `JSON_FILE` | job summary; count outputs |
| `gate.sh` | `SCAN_EXIT_CODE`, `SCAN_FAIL_ON`, optional `SCAN_STRICT` and `SCAN_MEASURED` | error message, exit 1 |

`install.sh` and `artifact-name.sh` keep their current contracts.
