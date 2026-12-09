#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

uris() { jq -r '.runs[].results[].locations[0].physicalLocation.artifactLocation.uri' "$WORK/s.sarif" | tr -d '\r'; }
run_fix() { SARIF_FILE="$WORK/s.sarif" PATH_PREFIX="$1" bash "$ROOT/scripts/fix-paths.sh"; }

cp "$ROOT/tests/fixtures/mixed.sarif" "$WORK/s.sarif"
before=$(uris)
run_fix "" || fail "root"
assert_eq "$before" "$(uris)" "root unchanged"

run_fix "my app/é#1" || fail "prefix"
assert_contains "$(uris)" "my%20app/%C3%A9%231/java%20dir/A.java" "encoded prefix"

echo "not json" >"$WORK/s.sarif"
run_fix sub 2>/dev/null && fail "invalid SARIF must fail"
finish
