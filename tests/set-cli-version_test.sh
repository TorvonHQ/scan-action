#!/usr/bin/env bash
# The backticks in the expected table rows are literal Markdown.
# shellcheck disable=SC2016
set -uo pipefail
. "$(dirname "$0")/assert.sh"

script="$ROOT/.github/scripts/set-cli-version.sh"
files=(action.yml README.md specs/001-scan-action-v1/contracts/action.md)

reset_copy() {
  rm -rf "${WORK:?}/repo"
  for file in "${files[@]}"; do
    mkdir -p "$WORK/repo/$(dirname "$file")"
    cp "$ROOT/$file" "$WORK/repo/$file"
  done
}
run_set() { # version
  (cd "$WORK/repo" && bash "$script" "$1" 2>&1)
}

reset_copy
log=$(run_set 99.1.2) || fail "newer version should be applied: $log"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "99.1.2"' "action default"
assert_contains "$(cat "$WORK/repo/README.md")" '| `version` | `99.1.2` |' "readme"
assert_contains "$(cat "$WORK/repo/specs/001-scan-action-v1/contracts/action.md")" '| `version` | `99.1.2` |' "contract"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "."' "other defaults untouched"
assert_eq "changed" "$(printf '%s' "$log" | tail -n 1)" "reports a change"

log=$(run_set 99.1.2) || fail "same version should succeed: $log"
assert_eq "unchanged" "$log" "same version"

log=$(run_set 0.0.1) || fail "older version should succeed: $log"
assert_eq "unchanged" "$log" "never downgrades"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "99.1.2"' "still newer"

for bad in "" "v1.0.0" "1.0" "1.0.0-rc.1" '1.0.0"; echo x'; do
  log=$(run_set "$bad") && fail "version [$bad] must fail"
  assert_contains "$log" "Invalid CLI version" "version [$bad]"
done
finish
