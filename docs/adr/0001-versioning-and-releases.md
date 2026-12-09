# ADR 0001: Versioning and releases

- **Status:** Accepted
- **Date:** 2026-12-09

## Context

Users reference the Action by a Git ref, such as `TorvonHQ/scan-action@v1`. They need to receive
fixes without editing their workflows, and must not be broken by an incompatible change. The
Action's version is independent of the Torvon CLI's.

## Decision

Two kinds of tags:

| Tag | Moves? | Created by |
|---|---|---|
| `vMAJOR.MINOR.PATCH` (`v1.0.1`) | Never | release-please |
| `vMAJOR` (`v1`) | Yes, to the newest release of that major | The release workflow |

| Release | `v1` points to | `v2` points to |
|---|---|---|
| `v1.0.0` | `v1.0.0` | does not exist |
| `v1.0.1` (fix) | `v1.0.1` | does not exist |
| `v1.1.0` (compatible feature) | `v1.1.0` | does not exist |
| `v2.0.0` (breaking change) | `v1.1.0` | `v2.0.0` |

A new major is required when a change breaks people who already use the Action: removing or
renaming an input or output, or changing a default behavior.

## Releasing

Releases are automated with [release-please](https://github.com/googleapis/release-please),
configured in `release-please-config.json` and `.release-please-manifest.json`.

1. Merge pull requests into `main`. Their titles follow Conventional Commits and decide the next
   version: `fix:` is a patch, `feat:` a minor, `!` a major.
2. release-please opens a release pull request, and keeps it up to date, with the version and
   `CHANGELOG.md`.
3. Merge that pull request. `.github/workflows/release.yml` runs the tests, creates the tag and
   the GitHub release, and moves the major tag.

Nothing is published until a maintainer merges the release pull request.

Only `feat:`, `fix:`, `perf:`, `revert:` and breaking changes produce a release. A dependency update in `action.yml`
merged as `ci:` reaches users with the next release; title it `fix:` if it must ship now.

## Torvon CLI version

The Action pins a default CLI version instead of using the latest one, so that a user's CI does
not change without a release of the Action, and every release runs a CLI it was tested with.

`.github/workflows/update-cli.yml` checks daily for a newer stable CLI and opens a pull request
titled `fix: update torvon cli to X.Y.Z`. Merging it leads to a new release of the Action. The
workflow uses `RELEASE_PLEASE_TOKEN` when set, so that the tests run on that pull request.

## Releasing a new major

1. Use `!` in the pull request title (`feat!: ...`) and explain how to migrate.
2. In the same pull request, update the usage examples in `README.md` (`@v1` to `@v2`), the
   supported versions in `SECURITY.md` and `specs/001-scan-action-v1/contracts/action.md`.
3. Merge the release pull request, which proposes `v2.0.0`. The workflow creates `v2`; `v1` stays
   where it was.

## Repository settings

- **Settings > Actions > General:** enable "Allow GitHub Actions to create and approve pull
  requests". Without it, release-please cannot open the release pull request.
- Optional secret `RELEASE_PLEASE_TOKEN`: without it, checks do not start on the release pull
  request. Use a fine-grained token limited to this repository, with read and write access to
  Contents, Pull requests and Issues. Do not use a classic token.
- With that token set, require the test checks in branch protection for `main`.

## If tests fail after merging the release pull request

Nothing is published at that moment, but the next push to `main` that passes would publish the
release **on the commit that failed**. Before merging anything else, remove the
`autorelease: pending` label from the merged release pull request, then fix the problem.

## Rules

- **Do not** create, move or delete any version tag by hand.
- **Do not** reuse a version. To fix a bad release, publish a new patch.
- **Do not** ship a breaking change in a minor or patch release.
- **Do not** edit the version in `.release-please-manifest.json` by hand.

## Consequences

- `@v1` users get fixes and features automatically, so a bad release reaches them at once.
  Users who want to avoid that can use `@v1.0.1` or, more strictly, a commit SHA.
- Releases come only from `main`. Once `v2` work is there, a `v1` fix needs the workflow to also
  run release-please for a `release/v1` branch. Change that first if `v1` must still receive
  fixes.
