#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

SCAN_EXIT_CODE=0 SCAN_FAIL_ON=high bash "$ROOT/scripts/gate.sh" || fail "exit 0 passes"
out=$(SCAN_EXIT_CODE=1 SCAN_FAIL_ON=high bash "$ROOT/scripts/gate.sh") && fail "exit 1 fails"
assert_contains "$out" "::error::" annotation
assert_contains "$out" "fail-on: high" level
for code in 0 1; do
  out=$(SCAN_EXIT_CODE=$code SCAN_FAIL_ON=none SCAN_MEASURED=0 bash "$ROOT/scripts/gate.sh") &&
    fail "nothing measured fails with exit $code"
  assert_contains "$out" "measured no target" "nothing measured, exit $code"
done
SCAN_EXIT_CODE=0 SCAN_FAIL_ON=high SCAN_MEASURED=2 SCAN_STRICT=true bash "$ROOT/scripts/gate.sh" ||
  fail "measured targets and exit 0 pass"
out=$(SCAN_EXIT_CODE=1 SCAN_FAIL_ON=high SCAN_MEASURED=1 SCAN_STRICT=true bash "$ROOT/scripts/gate.sh") &&
  fail "strict exit 1 fails"
assert_contains "$out" "fail-on: high" "strict names fail-on"
assert_contains "$out" "strict" "strict is named"
out=$(SCAN_EXIT_CODE=1 SCAN_FAIL_ON=none SCAN_MEASURED=1 SCAN_STRICT=true bash "$ROOT/scripts/gate.sh") &&
  fail "strict with fail-on none fails"
assert_contains "$out" "strict" "only strict"
assert_not_contains "$out" "fail-on" "fail-on none is not blamed"
out=$(SCAN_EXIT_CODE=1 SCAN_FAIL_ON='' SCAN_MEASURED=1 SCAN_STRICT=true bash "$ROOT/scripts/gate.sh")
assert_not_contains "$out" "fail-on" "empty fail-on is none"
finish
