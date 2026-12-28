# Torvon/Scan Action

[![Release](https://github.com/TorvonHQ/scan-action/actions/workflows/release.yml/badge.svg?branch=main)](https://github.com/TorvonHQ/scan-action/actions/workflows/release.yml)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

Find cryptography use in supported source, configuration and dependency files on every push and
pull request. This Action runs the
[Torvon CLI](https://github.com/TorvonHQ/torvon), shows the findings in GitHub and produces a
Cryptography Bill of Materials (CBOM) in CycloneDX format.

- [Quick start](#quick-start)
- [What you get](#what-you-get)
- [Examples](#examples)
- [Inputs](#inputs)
- [Outputs](#outputs)
- [Permissions](#permissions)
- [What is analyzed](#what-is-analyzed)
- [Security and privacy](#security-and-privacy)
- [Troubleshooting](#troubleshooting)
- [Versioning](#versioning)
- [Contributing](#contributing)
- [License](#license)

## Quick start

Create `.github/workflows/torvon.yml`:

```yaml
name: torvon
on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read
  security-events: write # upload findings to code scanning
  pull-requests: read # annotate changed files first

jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: TorvonHQ/scan-action@v1
```

No Torvon account, API key or configuration file is needed. By default, findings **do not fail
the job**.

## What you get

| Where | What |
|---|---|
| Job summary | Number of findings per severity |
| Annotations | Findings on the affected lines, files changed by the pull request first |
| Security tab | Code scanning alerts, when the repository and run allow the upload |
| Artifacts (opt-in) | The CBOM and the SARIF report |

## Examples

### Fail the job on severe findings

```yaml
- uses: TorvonHQ/scan-action@v1
  with:
    fail-on: high
```

`fail-on` looks at **every** finding in the scanned folder, including old ones, so on an existing
codebase it can fail from the first run. To block only the alerts a pull request introduces, use
the code scanning check in your repository settings instead.

### Skip test folders

```yaml
- uses: TorvonHQ/scan-action@v1
  with:
    exclude: |
      **/test/**
      **/tests/**
```

Write one glob pattern per line. Patterns are relative to the folder in `path`, and `*` also
matches `/`. Excluded files are not scanned, so they do not count for `fail-on`.

### Scan only some languages

```yaml
- uses: TorvonHQ/scan-action@v1
  with:
    lang: java,ts
```

The values are `java`, `csharp`, `ts`, `js` and `terraform`. Dependency files of other languages are skipped
too, and .NET configuration files are read only when `csharp` is selected.

### Keep the CBOM and SARIF

```yaml
- uses: TorvonHQ/scan-action@v1
  with:
    upload-artifacts: true
    artifact-name: crypto-reports
```

Artifacts are off by default. Read [Security and privacy](#security-and-privacy) before you turn
them on in a public repository.

### Scan several folders of a monorepo

```yaml
jobs:
  scan:
    runs-on: ubuntu-latest
    strategy:
      fail-fast: false
      matrix:
        service: [api, billing]
    steps:
      - uses: actions/checkout@v7
      - uses: TorvonHQ/scan-action@v1
        with:
          path: services/${{ matrix.service }}
          category: torvon-${{ matrix.service }}
```

Give each folder its own `category`, so that its code scanning results are kept apart from the
others. This is required when the Action runs more than once in the same job; otherwise the later
uploads are rejected.

### Use the results in a later step

```yaml
- uses: TorvonHQ/scan-action@v1
  id: torvon
- run: echo "$TOTAL findings, $CRITICAL critical"
  env:
    TOTAL: ${{ steps.torvon.outputs.findings }}
    CRITICAL: ${{ steps.torvon.outputs.critical }}
```

## Inputs

All inputs are optional.

| Name | Default | Description |
|---|---|---|
| `path` | `.` | Folder to scan, inside the workspace |
| `exclude` | empty | Glob patterns of paths to skip, one per line, relative to `path` |
| `lang` | empty (all) | Languages to scan, comma-separated: `java`, `csharp`, `ts`, `js`, `terraform` |
| `fail-on` | `none` | Fail when a finding is at or above this severity: `critical`, `high`, `medium`, `low`, `info` or `none` |
| `version` | `0.2.0` | [Torvon CLI version](https://github.com/TorvonHQ/torvon/releases) |
| `upload-sarif` | `true` | Upload findings to code scanning when allowed |
| `category` | empty | Code scanning category |
| `upload-artifacts` | `false` | Store the CBOM and SARIF as workflow artifacts |
| `artifact-name` | empty | Artifact name; empty generates a unique one |

`TORVON_*` environment variables set in your workflow are ignored. Use the inputs.

## Outputs

| Name | Description |
|---|---|
| `findings` | Total number of findings |
| `critical`, `high`, `medium`, `low`, `info` | Number of findings per severity |
| `sarif-file` | Path of the SARIF report on the runner |
| `cbom-file` | Path of the CBOM on the runner |
| `sarif-uploaded` | `true` when the code scanning upload succeeded |

`info` is `0`: the SARIF report of this Action leaves informational findings out. They are in
the CBOM.

SARIF paths are relative to the repository root. CBOM paths are relative to the scanned folder.

## Permissions

| Permission | Used for | Without it |
|---|---|---|
| `contents: read` | Checkout | The checkout of a private repository fails |
| `security-events: write` | Code scanning upload | The upload is skipped and the job continues |
| `pull-requests: read` | Annotating changed files first | Where it is required, annotations are ordered by severity only |

Private repositories may also need `actions: read` for the upload. Pull requests from forks get a
read-only token, so the upload is skipped there.

## What is analyzed

- **Source code:** Java, C#, TypeScript and JavaScript.
- **Terraform:** some declarations of AWS keys, certificates, load balancers and CloudFront, and
  `tls_private_key`.
- **Configuration and dependency files:** some of them. See the
  [CLI documentation](https://github.com/TorvonHQ/torvon#what-is-analyzed) for the list.

**A scan with no findings does not mean that a repository is safe.** Other languages and committed
key and certificate files are among the things that are
[not analyzed](https://github.com/TorvonHQ/torvon#what-is-not-analyzed).

Torvon CLI 0.2.0 changes the names and classes of assets in the CBOM, so a comparison with a CBOM
from an earlier version shows differences. Its new rules and Terraform scanning can add findings
that trip `fail-on`.

### Supported runners

Linux x86_64 and Windows x86_64. macOS and ARM64 are not supported. Self-hosted runners need
Bash, `curl`, `jq`, `sha256sum`, `tar` and `grep`. Windows runners also need the `tar.exe` that
ships with Windows.

## Security and privacy

- **Where your code goes:** the scan runs on your runner, and the
  [CLI is documented](https://github.com/TorvonHQ/torvon#readme) to use no network and no
  telemetry. The Action's scripts contact only GitHub: to download the CLI, to read the pull
  request's file list and, depending on your inputs, to upload the reports. Findings also appear
  in annotations, the job summary and the job log. Nothing is sent to Torvon.
- **Reports are sensitive:** they say where cryptography is used in your code. On public
  repositories, other people can download workflow artifacts, which is why `upload-artifacts` is
  off by default. Annotations and job logs are visible to people who can see the run.
- **Download verification:** the SHA256 of the CLI is compared with the `SHA256SUMS` file of the
  same release. This detects a damaged download, not a compromised release.
- **Pinning:** to run the Action code you reviewed, pin it to a full commit SHA:
  `uses: TorvonHQ/scan-action@<commit-sha>`. This does not pin the CLI binary, which is
  downloaded from the release named by `version`.

To report a vulnerability, see [SECURITY.md](SECURITY.md). Do not open a public issue.

## Troubleshooting

| Message | What to do |
|---|---|
| `No source files were analyzed` | Run `actions/checkout` before this Action and check `path`, `exclude` and `lang` |
| `Code scanning upload was skipped` | Check that code scanning is available for the repository, that the job has `security-events: write` and that the pull request is not from a fork. The upload step log has the reason |
| `Could not read the changed files of the pull request` | Grant `pull-requests: read` |
| `The annotation list is partial` | GitHub limits annotations per step. Use the Security tab or the SARIF report for the full list |
| `Unsupported platform` | Use a Linux or Windows x86_64 runner |
| `Download failed` | Check that the `version` input names an existing CLI release |
| `Configuration error` | The message names the input to fix |

Download, checksum, configuration and scan errors fail the job whatever `fail-on` is set to. A
failed code scanning upload does not.

## Versioning

The Action has its own version numbers, separate from the CLI's. `@v1` follows the latest `v1`
release. A change that breaks inputs, outputs or default behavior ships as `v2`.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[Apache 2.0](LICENSE). See [NOTICE](NOTICE).
