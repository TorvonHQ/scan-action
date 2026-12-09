#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

SCAN_EXIT_CODE=0 SCAN_FAIL_ON=high bash "$ROOT/scripts/gate.sh" || fail "exit 0 passes"
out=$(SCAN_EXIT_CODE=1 SCAN_FAIL_ON=high bash "$ROOT/scripts/gate.sh") && fail "exit 1 fails"
assert_contains "$out" "::error::" annotation
assert_contains "$out" "fail-on: high" level
finish
