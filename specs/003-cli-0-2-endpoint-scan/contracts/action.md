# Contract: `TorvonHQ/scan-action/endpoint@v1`

## Root action (`TorvonHQ/scan-action@v1`)

Only two changes: the `version` default is `0.2.0`, and `lang` also takes `terraform`.

## Inputs

| Input | Default | Valid values |
|---|---|---|
| `targets` | required | targets file inside the workspace |
| `fail-on` | `none` | `critical`, `high`, `medium`, `low`, `info`, `none` |
| `strict` | `false` | `true`, `false` |
| `ca-file` | empty | file inside the workspace; replaces the system trust store |
| `timeout` | empty (`5s`) | whole number above 0 with `ms`, `s` or `m`, at most one day |
| `concurrency` | empty (`4`) | whole number, 1 or more; the scanner uses at most 256 |
| `version` | `0.2.0` | `MAJOR.MINOR.PATCH`, `0.1.3` or later |
| `upload-artifacts` | `false` | `true`, `false` |
| `artifact-name` | empty (unique name) | a valid artifact name |
| `retention-days` | empty (repository default) | whole number, 1 to 400 |

## Outputs

`findings`, `critical`, `high`, `medium`, `low`, `info`, `targets-total`, `targets-measured`,
`cbom-file`, `json-file`, `text-file`, `html-file`.

## Behavior

| Case | Result |
|---|---|
| invalid input | fails before any connection; the message names the input |
| some targets not measured, default inputs | success; counted as not measured |
| certificate chain not valid | counted in the summary; does not fail the step |
| no target measured | reports everything, then fails |
| `strict: true` and a target not measured | reports everything, then fails; the message names `strict` |
| finding at or above `fail-on` | reports everything, then fails |
| scanner exit 2 | fails as an error |
| artifact name already used | the upload step fails |

Permissions: `contents: read` for the checkout. No token, no annotations, no code scanning.
