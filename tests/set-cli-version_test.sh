#!/usr/bin/env bash
# The backticks in the expected table rows are literal Markdown.
# shellcheck disable=SC2016
set -uo pipefail
. "$(dirname "$0")/assert.sh"

script="$ROOT/.github/scripts/set-cli-version.sh"
files=(action.yml endpoint/action.yml README.md specs/001-scan-action-v1/contracts/action.md)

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

default_of() { sed -n '/^  version:/,/default:/ s/.*default: "\([0-9.]*\)".*/\1/p' "$ROOT/$1"; }
assert_eq "$(default_of action.yml)" "$(default_of endpoint/action.yml)" "both actions default to the same CLI"

reset_copy
log=$(run_set 99.1.2) || fail "newer version should be applied: $log"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "99.1.2"' "action default"
assert_contains "$(cat "$WORK/repo/endpoint/action.yml")" 'default: "99.1.2"' "endpoint default"
assert_contains "$(cat "$WORK/repo/README.md")" '| `version` | `99.1.2` |' "readme"
assert_contains "$(cat "$WORK/repo/specs/001-scan-action-v1/contracts/action.md")" '| `version` | `99.1.2` |' "contract"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "."' "other defaults untouched"
assert_eq "changed" "$(printf '%s' "$log" | tail -n 1)" "reports a change"

log=$(run_set 99.1.2) || fail "same version should succeed: $log"
assert_eq "unchanged" "$log" "same version"

log=$(run_set 0.0.1) || fail "older version should succeed: $log"
assert_eq "unchanged" "$log" "never downgrades"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "99.1.2"' "still newer"

reset_copy
sed -i '/^  version:/,/default:/ s/default: "[0-9.]*"/default: "0.1.3"/' "$WORK/repo/endpoint/action.yml"
sed -i '/^  version:/,/default:/ s/default: "[0-9.]*"/default: "99.0.0"/' "$WORK/repo/action.yml"
log=$(run_set 98.0.0) || fail "one action behind: $log"
assert_contains "$(cat "$WORK/repo/endpoint/action.yml")" 'default: "98.0.0"' "the one behind is updated"
assert_contains "$(cat "$WORK/repo/action.yml")" 'default: "99.0.0"' "the newer one is kept"
run_set 99.1.2 >/dev/null || fail "restore"

for bad in "" "v1.0.0" "1.0" "1.0.0-rc.1" '1.0.0"; echo x'; do
  log=$(run_set "$bad") && fail "version [$bad] must fail"
  assert_contains "$log" "Invalid CLI version" "version [$bad]"
done
finish
