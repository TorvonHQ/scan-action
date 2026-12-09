#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

run_annotate() { # fixture changed-list
  SARIF_FILE="$ROOT/tests/fixtures/$1" CHANGED_FILES="$2" bash "$ROOT/scripts/annotate.sh" || fail "annotate $1"
}
files() { sed -n 's/^::[a-z]* file=\([^,]*\),.*/\1/p' | tr '\n' ' ' | sed 's/ $//'; }

out=$(run_annotate mixed.sarif "")
assert_contains "$out" "ordered by severity only" "log line"
assert_eq "z.java a.java java dir/A.java c.java b.java a.java" "$(echo "$out" | files)" "severity order"
assert_contains "$out" "::error file=z.java,line=9,title=Torvon critical%3A r-crit::critical one" format
assert_contains "$out" "::warning file=c.java" "warning level"
assert_contains "$out" "::notice file=a.java" "notice level"

printf 'b.java\njava dir/A.java\n' >"$WORK/changed"
out=$(run_annotate mixed.sarif "$WORK/changed")
assert_eq "java dir/A.java b.java z.java a.java c.java a.java" "$(echo "$out" | files)" "changed first"

assert_eq 10 "$(run_annotate many.sarif "" | grep -c '^::error')" cap

out=$(run_annotate hostile.sarif "")
assert_eq 1 "$(echo "$out" | grep -c '^::')" "one command only"
assert_contains "$out" "file=bad%0A%3A%3Aerror%2Cx.java," "escaped file name"
assert_contains "$out" "%250A" "escaped percent"

assert_not_contains "$(run_annotate empty.sarif "")" "::" "no annotations"
finish
