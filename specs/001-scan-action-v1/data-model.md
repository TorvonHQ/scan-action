# Data Model: Torvon/Scan Action v1

## Finding (normalized)

Produced by `scripts/lib/findings.sh` from SARIF, one tab-separated line per finding.

| Field | Source | Rule |
|---|---|---|
| severity | `properties.severity` | `critical`, `high`, `medium`, `low`, `info` |
| uri | first location `artifactLocation.uri` | kept percent-encoded, decoded where used; relative to repository root |
| line | `region.startLine` | `1` when absent |
| rule | `ruleId` | |
| message | `message.text` | tabs and newlines replaced by spaces |

Order: severity (critical first), then uri, then line. For annotations on a pull request, findings
whose uri is in the changed-file list come first, keeping that order within each group.

## Scan result

| Field | Meaning |
|---|---|
| exit code | `0` or `1`; `2` or anything else ends the Action as an error |
| SARIF file | `torvon.sarif`, paths rewritten |
| CBOM file | `torvon.cbom.json`, unchanged |
| counts | number of findings per severity |
| left out / incomplete | SARIF run properties, shown in the summary when above zero |

## States

installed → scanned → reported → passed, or failed by gate.
Download, verification, configuration, or scan errors go straight to failed with an error message.
