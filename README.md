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
- [Endpoint scan](#endpoint-scan)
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
  [CLI is documented](https://github.com/TorvonHQ/torvon#readme) to use no network for `scan repo`
  and to send no telemetry. Apart from the targets of the [endpoint scan](#endpoint-scan), the
  Actions' steps contact only GitHub: to download the CLI, to read the pull request's file list and,
  depending on your inputs, to upload the reports. Findings also appear in annotations, the job
  summary and the job log. Nothing is sent to Torvon.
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

## Endpoint scan

`TorvonHQ/scan-action/endpoint@v1` checks, with `torvon scan endpoint`, which of a set of key
exchange groups and TLS versions your TLS endpoints accept, and the certificates they send.
**List only hosts you are allowed to connect to.**

It does not probe every group, gives findings only for the leaf certificate, does not check
revocation, and does not cover STARTTLS or the server behind a CDN or proxy. See
[what is not measured](https://docs.torvon.io/reference/scan-endpoint#what-is-not-measured).

Put one target per line in a file in your repository, such as `hosts.txt`:

```text
# Blank lines and lines starting with # are skipped.
www.example.com
api.example.com:8443
192.0.2.10 sni=www.example.com
```

A target is a host name, an IPv4 address or a bracketed IPv6 address, with an optional port (443
by default), or an `https://` URL. `sni=NAME` sends another server name, for example to reach an
origin behind a load balancer. One run accepts at most 10,000 targets.

### Scheduled scan

```yaml
name: endpoints
on:
  schedule:
    - cron: "0 6 * * 1"
  workflow_dispatch:
permissions:
  contents: read
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: TorvonHQ/scan-action/endpoint@v1
        with:
          targets: hosts.txt
          fail-on: high
```

The job summary shows the number of targets, how many were measured, the findings per severity
and per rule, and how many certificate chains did not validate. It holds no host name, address or
certificate value, and the action prints no scanner output to the log and writes no annotations.
The [rule list](https://docs.torvon.io/reference/scan-endpoint) says what each rule id means.

### Internal endpoints with a private CA

```yaml
runs-on: [self-hosted, linux, x64]
steps:
  - uses: actions/checkout@v7
    with:
      persist-credentials: false
  - uses: TorvonHQ/scan-action/endpoint@v1
    with:
      targets: internal-hosts.txt
      ca-file: certs/company-ca.pem
```

`ca-file` **replaces** the system trust store, so a certificate from a public CA does not validate
in the same run. The `SSL_CERT_FILE` and `SSL_CERT_DIR` environment variables of the runner also
replace it. A chain that does not validate is counted in the summary; the target is still measured
and the step does not fail because of it.

### Several environments

```yaml
strategy:
  fail-fast: false
  matrix:
    environment: [production, staging]
runs-on: ubuntu-latest
steps:
  - uses: actions/checkout@v7
  - uses: TorvonHQ/scan-action/endpoint@v1
    with:
      targets: targets/${{ matrix.environment }}.txt
      upload-artifacts: true
      artifact-name: endpoints-${{ matrix.environment }}
      retention-days: 30
```

Each step has its own outputs and report files. Two uploads cannot use the same `artifact-name`.

### Inputs

| Name | Default | Description |
|---|---|---|
| `targets` | required | Targets file inside the workspace |
| `fail-on` | `none` | Fail when a finding is at or above `critical`, `high`, `medium`, `low` or `info` |
| `strict` | `false` | `true` also fails the step when any target was not measured |
| `ca-file` | empty | PEM file inside the workspace; replaces the system trust store |
| `timeout` | empty (`5s`) | Time for each step of a connection, such as `500ms`, `5s` or `2m`, at most one day |
| `concurrency` | empty (`4`) | Targets probed at the same time; the CLI uses at most 256 |
| `version` | `0.2.0` | [Torvon CLI version](https://github.com/TorvonHQ/torvon/releases), 0.1.3 or later |
| `upload-artifacts` | `false` | Store the CBOM, JSON, text and HTML reports as one artifact |
| `artifact-name` | empty | Artifact name; empty generates a unique one |
| `retention-days` | empty | Days to keep the artifact, 1 to 400, within the limit of your repository; empty uses its default |

`TORVON_*` environment variables set in your workflow are ignored.

### Outputs

| Name | Description |
|---|---|
| `findings` | Total number of findings |
| `critical`, `high`, `medium`, `low`, `info` | Number of findings per severity, informational ones included |
| `targets-total`, `targets-measured` | Number of targets, and of targets measured |
| `cbom-file`, `json-file`, `text-file`, `html-file` | Paths of the reports on the runner, uploaded or not |

### When the step fails

| Case | Result |
|---|---|
| No target was measured | Fails |
| Some targets were not measured | Succeeds, unless `strict` is `true` |
| A finding at or above `fail-on` | Fails |
| Invalid input, download or scan error | Fails |

In the first three cases the summary, the outputs and the artifact are written first. A line the
CLI cannot read counts as a target that was not measured. There is no way to suppress a rule or a
target: `fail-on` is the only gate on findings. A run without findings does not show that an
endpoint is safe.

### Safety

- The runner connects to every host in the targets file. Run this on `schedule`,
  `workflow_dispatch` or pushes to a protected branch. **Do not run it on untrusted pull
  requests** (`pull_request` or `pull_request_target`), above all on self-hosted runners: a pull
  request can change the targets or the workflow.
- Everyone who can read the repository sees the targets file. Do not put credentials in it.
- The reports name your hosts, addresses and certificates. On public repositories, other people
  can download workflow artifacts.
- The action needs only `contents: read`, for the checkout, and does not use the workflow token.
  Besides the targets, its steps contact only GitHub, to download the CLI and to upload the
  artifact.
- The CLI is downloaded only from its GitHub release, and there is no option for a mirror: a
  runner without access to GitHub cannot use this action.
- Pin the action to a commit (`TorvonHQ/scan-action/endpoint@<commit-sha>`) and the CLI with
  `version`.
- Self-hosted runners need the tools listed in [Supported runners](#supported-runners).

## Versioning

The Action has its own version numbers, separate from the CLI's. `@v1` follows the latest `v1`
release. A change that breaks inputs, outputs or default behavior ships as `v2`.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[Apache 2.0](LICENSE). See [NOTICE](NOTICE).
