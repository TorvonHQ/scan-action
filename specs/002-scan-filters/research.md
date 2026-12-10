# Research: Scan Filters

Source read at CLI tag `v0.1.1`. No binary was run locally.

## CLI behavior

- `--exclude <GLOB>` can be repeated. The glob is matched against the path relative to the scanned
  folder, with `/` separators, and `*` also matches `/`.
- An invalid glob exits with code 2 and names the pattern.
- `--lang` takes a comma-separated list of `java`, `csharp`, `ts` and `js`. Another value is a
  usage error (exit 2).
- `--lang` also filters dependency manifests by the languages they belong to.

## Decisions

### One pattern per line

- **Rationale**: commas are valid inside a glob (`{test,tests}`).
- **Alternatives**: comma-separated, which would break such patterns.

### The CLI validates `lang`

- **Rationale**: the list depends on the CLI version, which the user can change.
- **Alternatives**: a copy of the list in `scan.sh`, which would drift.

### `--option=value` form

- **Rationale**: a value can never be read as a separate option.

### Disable Git Bash path conversion for `--exclude=`

- **Rationale**: Git Bash rewrites arguments that look like Unix paths before a Windows program
  receives them.
- **Alternatives**: `MSYS_NO_PATHCONV=1`, which would also stop the conversion of the scanned
  folder and output paths.
