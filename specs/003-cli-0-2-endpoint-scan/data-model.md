# Data Model: Endpoint Scan Action

## Target list

| Input | Form | Rule |
|---|---|---|
| `targets` | path | regular file inside the workspace, with a line that is not blank or a comment |

The CLI reads it with `--targets`, sorts the targets and removes repeats. Line format: research.md.

## Run result

| Field | Source |
|---|---|
| exit code | CLI: `0` passed, `1` gate, `2` error |
| reports | `torvon.cbom.json`, `torvon.findings.json`, `torvon-report.txt`, `torvon-report.html` in one new folder per step |
| `targets-total`, `targets-measured` | length of `.targets`; those with `status` equal to `ok` |
| findings per severity (`critical`, `high`, `medium`, `low`, `info`) | `.targets[].findings[].severity`; `informational` counts as `info` |
| findings per rule id | `.targets[].findings[].ruleId` |
| chains not valid (summary only) | targets with `validation.result` equal to `invalid`; the other values are `valid` and `not-run` |

Rules: `not measured = targets - measured`; `findings` is the sum of the five severities.

## States

`inputs invalid` → fail, nothing downloaded.
`scan error` (exit 2) → fail, no counts, no upload.
`scanned` (exit 0 or 1) → summary and outputs → optional upload → gate.
