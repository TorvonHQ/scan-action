# Research: Scanner 0.2.0 and Endpoint Scan Action

## Decisions

### Shared scripts for both actions

- **Decision**: the sub-action calls scripts in `../scripts/`.
- **Rationale**: one download and gate implementation, so FR-006 and FR-025 hold by reuse.
- **Alternatives**: copies under `endpoint/` (they would drift).

### Count with `jq`

- **Decision**: compute counts from the `json` report with `jq`.
- **Rationale**: `install.sh` already requires `jq` on every runner, so this adds no new
  requirement. The README lists it for self-hosted runners.
- **Alternatives**: parsing JSON in Bash (fragile); PowerShell (not on every Linux runner).

### Never print scanner output

- **Decision**: capture stdout and stderr and print neither.
- **Rationale**: a server controls certificate values, and FR-010 and SC-003 forbid them in the
  log. The cost is less detail when the scan fails.
- **Alternatives**: print under `::stop-commands::` as the root action does (the values would
  still be in the log).

### Validate before download

- **Decision**: one validation script runs first.
- **Rationale**: SC-007 and FR-008.

### `retention-days`

- **Decision**: empty, or a whole number from 1 to 400; empty is passed on and means the
  repository default.
- **Rationale**: FR-005. The `actions/upload-artifact` v7.0.2 README and `action.yml` give a
  minimum of 1 day, a maximum of 90 unless the repository settings change it, and the repository
  default when unset. They do not say what happens above the repository limit.

### One input, `targets`, holding a file path

- **Decision**: the action takes the path of a targets file and passes it with `--targets`.
- **Rationale**: same name and meaning as the scanner option; `sni=NAME`, invalid-line counting and
  line numbers work with no temporary file.
- **Alternatives**: a second input with inline lines (two ways to do one thing); one input that
  guesses between a path and a host (a mistyped file name would be scanned as a host).

## Scanner behavior: `scan endpoint` (0.2.0)

Source: `TorvonHQ/torvon` at tag `v0.2.0`, and https://docs.torvon.io/reference/scan-endpoint and
/changelog, read on 2026-12-28. The binary was run afterwards: see
"Verified with the binary".

- **Version**: the command and the four report files exist from 0.1.3. `html` is hidden from the
  help.
- **Targets**: positional `TARGET`s and `--targets <FILE>` are merged, sorted and de-duplicated;
  at most 10,000. File lines: `host`, `host:port`, `[v6]:port` or an `https://` URL, optionally
  followed by `sni=NAME`; blank and `#` lines are skipped; a line over 1024 bytes or unreadable is
  a target with status `invalid`. An invalid positional target is a usage error (exit 2). No
  target at all is exit 2.
- **Options**: `--fail-on`, `--strict`, `--timeout` (above 0, `ms`, `s` or `m`, at most one day),
  `--concurrency` (at least 1, capped at 256), `--ca-file` (PEM, at most 4 MiB), `-q`.
- **Report files**: `torvon.cbom.json`, `torvon.findings.json`, `torvon-report.html`,
  `torvon-report.txt`.
- **JSON**: `{"targets":[{"endpoint","status","findings":[{"ruleId","severity",...}],...}]}`.
  `status` is `ok` for a measured target. The lowest severity is written `informational`.
- **Certificates**: a chain that does not validate is recorded as `validation.result` `invalid`; the
  target is still measured and the exit code does not change.
- **Exit codes**: `0` passed; `1` a finding at or above `--fail-on`, or `--strict` with a target
  not measured; `2` usage, output or internal error.
- **Environment**: `TORVON_FORMAT`, `TORVON_OUT`, `TORVON_FAIL_ON`. `SSL_CERT_FILE` and
  `SSL_CERT_DIR` replace the system trust store: the documentation mentions it.
- **Connections**: at most 13 per target and one `HEAD /`; no redirect is followed and no other
  host is contacted (FR-016, FR-019).

## Root action with 0.2.0

Compared `v0.1.2` with `v0.2.0` in the same source.

- `scan repo` adds `terraform` to `--lang` and `.terraform` to the default excludes.
- The default format depends on the destination; the action passes `--format` and `--out`.
- With those options the closing counts, and the `0 files analyzed` warning, are still printed.
- The SARIF run properties `incomplete_files` and `findings_left_out` remain.
- CBOM asset names and classes change (marked breaking in the changelog).

## Verified with the binary (0.2.0, Windows, Git Bash, 2026-12-28)

Downloaded and checked with `scripts/install.sh`, run against local servers only.

- The call in plan.md works; it writes the four files and prints nothing with `-q`.
- Exit 0; exit 1 with `--fail-on=high` and with `--strict` and a closed port; exit 2 for a file
  with no target, a missing `--ca-file` and `--timeout=5`. The exit 2 messages hold file paths.
- A default `openssl s_server -groups X25519` with an RSA certificate gives `kx-rsa-key-transport`,
  `kx-classical-only` and `cert-classical-key`.
- `validation.result` is `valid` with the right `--ca-file` and `invalid` (`untrusted-issuer`)
  without it; the target is measured in both runs.
- A repeated line is scanned once. An unreadable line is `targets-file-line-N`, status `invalid`.
- A 302 answer to the `HEAD /` was not followed: the second listener got no connection (FR-019).
- The test certificates are created with their own `OPENSSL_CONF`, because the one in the
  environment can belong to another OpenSSL.

Still to run in CI: the Linux side and the hosted Windows runner.
