# Contributing to Torvon/Scan Action

Torvon/Scan Action is an open source project of Torvon. Issues and pull requests are welcome.

## Before your first pull request

Read the [Contributor License Agreement](CLA.md). It lets the maintainer also license your
contribution under other terms, including proprietary ones. A pull request is merged only after
its author accepts it, once, with this comment on the pull request:

> I have read CLA.md and I agree to it.

## Issues

Say which Action version and runner you used, your workflow step, what you expected and what
happened. Do not paste real keys, certificates, tokens or private code; reduce the case to a
small invented example. Report vulnerabilities as [SECURITY.md](SECURITY.md) explains.

Problems with what the scanner detects belong to
[TorvonHQ/torvon](https://github.com/TorvonHQ/torvon/issues).

## Development

You need Bash, `curl`, `jq`, `sha256sum`, `tar` and [ShellCheck](https://www.shellcheck.net/).

```bash
shellcheck scripts/*.sh scripts/lib/*.sh tests/*.sh .github/scripts/*.sh
bash tests/run.sh
```

The end-to-end tests run in GitHub Actions (`.github/workflows/test.yml`) on Ubuntu and Windows.

## Pull requests

- Fork the repository and branch from `main`, naming the branch `<type>/NNN`, where type is
  `feature`, `bugfix`, `hotfix`, `docs` or `chore`, and `NNN` is the number of the spec in
  `specs/`.
- The title follows [Conventional Commits](https://www.conventionalcommits.org/).
- `action.yml` only wires steps together; logic goes in `scripts/`, with a test in `tests/`.
- Behavior is the same on Linux and Windows.
- Never put `${{ }}` inside shell code; pass values through environment variables.
- Pin third-party actions to a full commit SHA.
- A change to inputs, outputs or defaults updates the README. A breaking one needs a new major
  version.
- Documentation, comments and messages are in English.

## Releases

Releases are automated with [release-please](https://github.com/googleapis/release-please). It
keeps a release pull request with the next version and changelog; a maintainer merges it to
publish. Do not create tags by hand.

Before releasing, read [ADR 0001: Versioning and releases](docs/adr/0001-versioning-and-releases.md).

## Project rules

The full project rules are in
[.specify/memory/constitution.md](.specify/memory/constitution.md).
