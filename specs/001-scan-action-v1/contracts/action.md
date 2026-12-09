# Contract: public interface of the Action

Changing anything here in a breaking way requires a new major version.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `path` | `.` | Folder to scan, inside the workspace |
| `fail-on` | `none` | `critical`, `high`, `medium`, `low`, `info`, `none` |
| `version` | `0.1.1` | Torvon CLI version |
| `upload-sarif` | `true` | Upload findings to code scanning when allowed |
| `category` | empty | Code scanning category; empty uses the upload action's default |
| `upload-artifacts` | `false` | Store the CBOM and SARIF as workflow artifacts |
| `artifact-name` | empty | Empty generates a unique name |

## Outputs

| Name | Meaning |
|---|---|
| `findings` | Total number of findings |
| `critical`, `high`, `medium`, `low`, `info` | Count per severity |
| `sarif-file`, `cbom-file` | Absolute paths on the runner |
| `sarif-uploaded` | `true` or `false` |

## Permissions

```yaml
permissions:
  contents: read
  security-events: write   # only for the code scanning upload
  pull-requests: read      # only to annotate changed files first
```

The Action uses the workflow's `github.token`. Without `pull-requests: read` where it is required,
annotations are ordered by severity only.

Private repositories may also need `actions: read` for the upload.

## Result

| Situation | Job step |
|---|---|
| Scan done, gate not tripped | succeeds |
| Finding at or above `fail-on` | fails after all reporting |
| Download, checksum, input, or scan error | fails immediately |
| Upload not allowed | succeeds, summary says it was skipped |
