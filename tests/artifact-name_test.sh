#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

export GITHUB_OUTPUT="$WORK/out"
run_name() { # requested-name
  : >"$GITHUB_OUTPUT"
  REPORT_ARTIFACT_NAME="$1" GITHUB_JOB=build RUNNER_OS=Linux bash "$ROOT/scripts/artifact-name.sh" 2>&1
}

run_name "" >/dev/null || fail "default"
assert_contains "$(output_of name)" "torvon-reports-build-Linux-" "default name"
run_name my-reports >/dev/null || fail "custom"
assert_eq my-reports "$(output_of name)" "custom name"
for bad in $'a\nsarif-file=x' 'a/b' 'a:b' 'a\b' 'a*b'; do
  log=$(run_name "$bad") && fail "name [$bad] must fail"
  assert_contains "$log" "Configuration error" "name [$bad]"
done
finish
