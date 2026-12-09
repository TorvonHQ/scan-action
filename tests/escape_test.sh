#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"
. "$ROOT/scripts/lib/escape.sh"
. "$ROOT/scripts/lib/output.sh"

input=$'100% a\nb\rc :,' # Git Bash drops a CR written inside $( )
assert_eq '100%25 a%0Ab%0Dc :,' "$(escape_data "$input")" "data"
assert_eq 'a%3Ab%2Cc%250A' "$(escape_property 'a:b,c%0A')" "property"

export GITHUB_OUTPUT="$WORK/out"
set_output name value
assert_eq value "$(output_of name)" "output written"
if (set_output bad $'a\nsarif-file=x') 2>/dev/null; then fail "newline must be rejected"; fi
assert_not_contains "$(cat "$GITHUB_OUTPUT")" "sarif-file=x" "no injection"
finish
