#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

export GITHUB_OUTPUT="$WORK/out"
run_summary() { # fixture upload-outcome no-files
  : >"$GITHUB_OUTPUT"
  : >"$WORK/summary"
  SARIF_FILE="$ROOT/tests/fixtures/$1" UPLOAD_OUTCOME="$2" NO_FILES_ANALYZED="$3" \
    GITHUB_STEP_SUMMARY="$WORK/summary" bash "$ROOT/scripts/summary.sh" || fail "summary failed for $1"
  text=$(cat "$WORK/summary")
}

run_summary mixed.sarif success false
assert_eq "6 1 2 1 1 1" "$(for k in findings critical high medium low info; do output_of $k; done | tr '\n' ' ' | sed 's/ $//')" counts
assert_contains "$text" "| High | 2 |" table
assert_contains "$text" "uploaded to code scanning" uploaded
assert_not_contains "$text" "partial" "not partial"

run_summary empty.sarif "" false
assert_contains "$text" "No findings were reported" none
assert_not_contains "$text" "secure" "no security claim"
assert_not_contains "$text" "code scanning" "no upload line without an outcome"

run_summary empty.sarif skipped true
assert_contains "$text" "No source files were analyzed" "zero files"
assert_contains "$text" "upload-sarif: false" "turned off"

run_summary no-region.sarif failure false
assert_contains "$text" "2 findings were left out" "left out"
assert_contains "$text" "1 files were not fully analyzed" incomplete
assert_contains "$text" "Likely causes" "upload failure"

run_summary many.sarif success false
assert_contains "$text" "annotation list is partial" partial
finish
