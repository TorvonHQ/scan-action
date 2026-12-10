#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

mkdir -p "$WORK/ws/sub dir" "$WORK/outside" "$WORK/tmp"
cat >"$WORK/torvon" <<'STUB'
#!/usr/bin/env bash
env | grep '^TORVON_' >"$STUB_DIR/env"
printf '%s\n' "$@" >"$STUB_DIR/args"
# jq is a native program on Windows, so Git Bash converts the arguments it receives like the CLI's.
if [ -n "${STUB_NATIVE:-}" ]; then
  for arg; do
    case "$arg" in --exclude=*) jq -rn '$ARGS.positional[0]' --args -- "$arg" ;; esac
  done | tr -d '\r' >"$STUB_DIR/native"
fi
while [ $# -gt 0 ]; do [ "$1" = --out ] && out=$2; shift; done
if [ "${STUB_EXIT:-0}" -le 1 ]; then
  echo '{}' >"$out/torvon.sarif"
  echo '{}' >"$out/torvon.cbom.json"
fi
[ -n "${STUB_WARN:-}" ] && echo "$STUB_WARN" >&2
exit "${STUB_EXIT:-0}"
STUB
chmod +x "$WORK/torvon"

export GITHUB_OUTPUT="$WORK/out"
run_scan() { # extra env assignments
  : >"$GITHUB_OUTPUT"
  env GITHUB_WORKSPACE="$WORK/ws" RUNNER_TEMP="$WORK/tmp" \
    STUB_DIR="$WORK" SCAN_BIN="$WORK/torvon" SCAN_PATH=. "$@" bash "$ROOT/scripts/scan.sh" 2>&1
}

log=$(run_scan TORVON_FAIL_ON=info TORVON_FORMAT=html) || fail "scan should succeed: $log"
assert_eq "" "$(cat "$WORK/env")" "TORVON_ variables unset"
assert_eq 0 "$(output_of exit-code)" "exit 0"
assert_eq "" "$(output_of prefix)" "root has no prefix"
assert_eq false "$(output_of no-files-analyzed)" "files analyzed"
[ -f "$(output_of sarif-file)" ] || fail "sarif output"
[ -f "$(output_of cbom-file)" ] || fail "cbom output"
assert_contains "$(tr '\n' ' ' <"$WORK/args")" "--format cbom,sarif" format
assert_contains "$(tr '\n' ' ' <"$WORK/args")" "--fail-on none" "default fail-on"
assert_contains "$log" "::stop-commands::" "CLI output cannot issue workflow commands"

run_scan SCAN_PATH="sub dir" STUB_EXIT=1 SCAN_FAIL_ON=high >/dev/null || fail "exit 1 is recorded, not fatal"
assert_eq 1 "$(output_of exit-code)" "exit 1"
assert_eq "sub dir" "$(output_of prefix)" prefix

run_scan SCAN_PATH="$WORK/ws/sub dir" >/dev/null || fail "absolute path inside the workspace"
assert_eq "sub dir" "$(output_of prefix)" "absolute prefix"

if command -v cygpath >/dev/null; then
  run_scan GITHUB_WORKSPACE="$(cygpath -w "$WORK/ws")" SCAN_PATH="sub dir" >/dev/null || fail "Windows workspace path"
  assert_eq "sub dir" "$(output_of prefix)" "Windows prefix"
fi

for code in 2 3; do
  run_scan STUB_EXIT=$code >/dev/null
  assert_eq 2 $? "CLI exit $code is an error"
done

run_scan STUB_WARN="warning: 0 files analyzed" >/dev/null
assert_eq true "$(output_of no-files-analyzed)" "zero files"

for bad in ../outside "$WORK/outside" missing; do
  log=$(run_scan SCAN_PATH="$bad") && fail "path [$bad] must fail"
  assert_contains "$log" "Configuration error" "path [$bad]"
done

ln -s "$WORK/outside" "$WORK/ws/link" 2>/dev/null
if [ -L "$WORK/ws/link" ]; then
  run_scan SCAN_PATH=link >/dev/null && fail "link leaving the workspace must fail"
fi

log=$(run_scan SCAN_FAIL_ON=nope) && fail "bad fail-on must fail"
assert_contains "$log" "Configuration error" "fail-on"

filter_args() { grep -E '^--(exclude|lang)' "$WORK/args"; }

run_scan SCAN_EXCLUDE= SCAN_LANG= >/dev/null || fail "empty filters"
assert_eq "" "$(filter_args)" "empty filters add no argument"

run_scan SCAN_EXCLUDE=$' \n\r\n' SCAN_LANG="  " >/dev/null || fail "blank filters"
assert_eq "" "$(filter_args)" "blank filters add no argument"

run_scan SCAN_EXCLUDE=$'**/test/**\r\n\n  docs/**  \n**/{a,b}/*\nmy dir/*\n--strict\n$(touch pwned)' >/dev/null ||
  fail "exclude patterns"
# shellcheck disable=SC2016 # `$(...)` must stay literal.
assert_eq '--exclude=**/test/**
--exclude=docs/**
--exclude=**/{a,b}/*
--exclude=my dir/*
--exclude=--strict
--exclude=$(touch pwned)' "$(filter_args)" "one argument per pattern, taken literally"

run_scan SCAN_EXCLUDE=$'my dir/*  \r\nother dir/*\r\n' >/dev/null || fail "CRLF patterns with spaces"
assert_eq '--exclude=my dir/*
--exclude=other dir/*' "$(filter_args)" "CRLF and trailing spaces removed"

if command -v cygpath >/dev/null; then
  run_scan SCAN_EXCLUDE=/docs STUB_NATIVE=1 >/dev/null || fail "pattern starting with /"
  assert_eq "--exclude=/docs" "$(cat "$WORK/native")" "a native program gets the pattern unchanged"
fi

run_scan SCAN_LANG="java, ts" >/dev/null || fail "lang list"
assert_eq "--lang=java,ts" "$(filter_args)" "lang without spaces"

finish
