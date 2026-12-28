#!/usr/bin/env bash
# The backticks in the expected rows are literal Markdown.
# shellcheck disable=SC2016
set -uo pipefail
. "$(dirname "$0")/assert.sh"

export GITHUB_OUTPUT="$WORK/out" GITHUB_STEP_SUMMARY="$WORK/summary"
run_summary() { # fixture
  : >"$GITHUB_OUTPUT"
  : >"$GITHUB_STEP_SUMMARY"
  JSON_FILE="$ROOT/tests/fixtures/$1" bash "$ROOT/scripts/endpoint-summary.sh" 2>&1
}

log=$(run_summary endpoint-mixed.json) || fail "summary: $log"
for pair in findings=6 critical=1 high=2 medium=1 low=1 info=1 targets-total=3 targets-measured=2; do
  assert_eq "${pair#*=}" "$(output_of "${pair%=*}")" "output ${pair%=*}"
done
summary=$(cat "$GITHUB_STEP_SUMMARY")
assert_contains "$summary" "| Targets | 3 |" targets
assert_contains "$summary" "| Measured | 2 |" measured
assert_contains "$summary" "| Not measured | 1 |" "not measured"
assert_contains "$summary" "| Critical | 1 |" severity
assert_contains "$summary" '| `kx-classical-only` | 2 |' "per rule"
assert_contains "$summary" "certificate chain did not validate: 1" chains
assert_not_contains "$summary" "example:443" "no host names"

run_summary endpoint-none-measured.json >/dev/null || fail "none measured"
summary=$(cat "$GITHUB_STEP_SUMMARY")
assert_contains "$summary" "Nothing was measured" "none measured"
assert_not_contains "$summary" "No findings" "never says no findings when nothing was measured"
assert_eq 0 "$(output_of targets-measured)" "measured 0"
assert_eq 2 "$(output_of targets-total)" "total 2"

printf '{"targets":[{"status":"ok","validation":{"result":"valid"},"findings":[]}]}\n' >"$WORK/clean.json"
: >"$GITHUB_STEP_SUMMARY"
JSON_FILE="$WORK/clean.json" bash "$ROOT/scripts/endpoint-summary.sh" || fail "no findings"
assert_contains "$(cat "$GITHUB_STEP_SUMMARY")" "does not show that an endpoint is safe" "no findings wording"

log=$(run_summary endpoint-hostile.json) || fail "hostile: $log"
all="$log$(cat "$GITHUB_STEP_SUMMARY" "$GITHUB_OUTPUT")"
for text in secret "::" "<img>"; do
  assert_not_contains "$all" "$text" "hostile report"
done
assert_contains "$all" '| `unknown` | 2 |' "rule ids outside the pattern"
assert_eq 1 "$(output_of info)" "unknown severity counts as info"
finish
