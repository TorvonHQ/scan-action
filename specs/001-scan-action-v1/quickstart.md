# Quickstart: validating the Action

## Prerequisites

Bash, `curl`, `jq`, `unzip` or `tar`, and ShellCheck.

## Local

```bash
shellcheck scripts/*.sh scripts/lib/*.sh tests/*.sh
bash tests/run.sh
```

Expected: no warnings and every test passes. Interfaces are in
[contracts/scripts.md](./contracts/scripts.md).

## End to end (GitHub Actions)

`.github/workflows/test.yml` runs on Ubuntu and Windows:

| Case | Expected |
|---|---|
| `path: testdata`, no other input | passes; `findings` is at least 1 |
| same, `fail-on: high`, `upload-artifacts: true` | step fails; reports and artifacts exist |
| `fail-on: nope` | step fails before reporting |
| scan of a subfolder | SARIF paths start with `testdata/` |
| two calls with `upload-artifacts: true` in one job | both artifacts are stored |
| `upload-artifacts: false` | passes; no artifact from that call |

## Manual, once

Open a pull request touching `testdata/` and confirm that its annotation comes before those of
unchanged files, and that the Security tab entry exists. Repeat from a fork and confirm the job passes with the upload reported as skipped.
