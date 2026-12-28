#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

mkdir -p "$WORK/tmp"
cat >"$WORK/torvon" <<'STUB'
#!/usr/bin/env bash
env | grep '^TORVON_' >"$STUB_DIR/env"
printf '%s\n' "$@" >"$STUB_DIR/args"
for arg; do case "$arg" in --out=*) out=${arg#--out=} ;; esac; done
echo '::error::secret-host.example'
echo 'secret-subject' >&2
if [ "${STUB_EXIT:-0}" -le 1 ]; then
  for name in torvon.cbom.json torvon.findings.json torvon-report.txt torvon-report.html; do
    [ "$name" = "${STUB_SKIP:-}" ] || echo x >"$out/$name"
  done
fi
exit "${STUB_EXIT:-0}"
STUB
chmod +x "$WORK/torvon"

export GITHUB_OUTPUT="$WORK/out"
run_scan() { # extra env assignments
  : >"$GITHUB_OUTPUT"
  env RUNNER_TEMP="$WORK/tmp" STUB_DIR="$WORK" SCAN_BIN="$WORK/torvon" SCAN_TARGETS=/ws/hosts.txt \
    "$@" bash "$ROOT/scripts/endpoint-scan.sh" 2>&1
}
args() { grep -v '^--out=' "$WORK/args" | tr '\n' ' '; }

log=$(run_scan TORVON_FAIL_ON=info TORVON_FORMAT=sarif TORVON_OUT=/x) || fail "scan: $log"
assert_eq "" "$(cat "$WORK/env")" "TORVON_ variables unset"
assert_eq "scan endpoint --targets=/ws/hosts.txt --format=cbom,json,text,html --fail-on=none -q " "$(args)" "default arguments"
assert_eq "" "$log" "nothing from the scanner is printed"
assert_eq 0 "$(output_of exit-code)" "exit 0"
for output in cbom-file json-file text-file html-file; do
  [ -f "$(output_of $output)" ] || fail "$output missing"
done
first=$(output_of json-file)
run_scan >/dev/null || fail "second scan"
[ "$first" != "$(output_of json-file)" ] || fail "two runs must not share a folder"

run_scan SCAN_FAIL_ON=high SCAN_STRICT=true SCAN_TIMEOUT=2s SCAN_CONCURRENCY=8 \
  "SCAN_CA_FILE=/ws/my ca.pem" >/dev/null || fail "all options"
assert_eq "scan endpoint --targets=/ws/hosts.txt --format=cbom,json,text,html --fail-on=high -q --strict --timeout=2s --concurrency=8 --ca-file=/ws/my ca.pem " "$(args)" "all options"
run_scan SCAN_STRICT=false >/dev/null || fail "strict false"
assert_not_contains "$(args)" "--strict" "strict false"

run_scan STUB_EXIT=1 >/dev/null || fail "exit 1 is recorded, not fatal"
assert_eq 1 "$(output_of exit-code)" "exit 1"

for code in 2 101; do
  log=$(run_scan STUB_EXIT=$code)
  assert_eq 2 $? "scanner exit $code is an error"
  assert_contains "$log" "exit code $code" "message"
  assert_not_contains "$log" "secret" "error path prints no scanner output"
  assert_eq "" "$(output_of json-file)" "no report outputs on error"
done

log=$(run_scan STUB_SKIP=torvon-report.html) && fail "missing report must fail"
assert_contains "$log" "torvon-report.html" "names the missing report"
finish
