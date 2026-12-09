#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"
. "$ROOT/scripts/lib/findings.sh"

list=$(findings_list "$ROOT/tests/fixtures/mixed.sarif")
assert_eq "critical high high medium low info" "$(echo "$list" | cut -f1 | tr '\n' ' ' | sed 's/ $//')" "severity order"
assert_eq "a.java" "$(echo "$list" | sed -n 2p | cut -f2)" "same severity ordered by uri"
assert_eq "" "$(findings_list "$ROOT/tests/fixtures/empty.sarif")" "empty list"
assert_eq "1" "$(findings_list "$ROOT/tests/fixtures/no-region.sarif" | cut -f3)" "default line"
assert_eq "1" "$(findings_list "$ROOT/tests/fixtures/hostile.sarif" | wc -l | tr -d ' ')" "one line per finding"

uri_decode 'java%20dir/a%5Cn.java'
assert_eq 'java dir/a\n.java' "$REPLY" "decoding keeps backslashes literal"

annotation_level critical; assert_eq error "$REPLY" critical
annotation_level low; assert_eq warning "$REPLY" low
annotation_level info; assert_eq notice "$REPLY" info

if findings_list "$ROOT/tests/assert.sh" >/dev/null 2>&1; then fail "invalid SARIF must fail"; fi
finish
