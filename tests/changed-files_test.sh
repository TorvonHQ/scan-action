#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

mkdir -p "$WORK/stub" "$WORK/tmp"
cat >"$WORK/stub/curl" <<'STUB'
#!/usr/bin/env bash
cat >/dev/null # the token arrives on stdin
printf '%s\n' "$*" >>"$STUB_DIR/args"
[ -n "${STUB_FAIL:-}" ] && exit 22
for url; do :; done
case "$url" in
  *'&page=1') jq -n '[range(100) | {filename: "f\(.).java"}]' ;;
  *) echo '[{"filename":"java dir/A.java"}]' ;;
esac
STUB
chmod +x "$WORK/stub/curl"
echo '{"pull_request":{"number":7}}' >"$WORK/pr.json"
echo '{"ref":"refs/heads/main"}' >"$WORK/push.json"

export GITHUB_OUTPUT="$WORK/out"
run_changed() { # event extra-env
  : >"$GITHUB_OUTPUT"
  : >"$WORK/args"
  env GH_TOKEN=s3cret GITHUB_API_URL=https://api.github.test GITHUB_REPOSITORY=o/r \
    GITHUB_EVENT_PATH="$WORK/$1" RUNNER_TEMP="$WORK/tmp" STUB_DIR="$WORK" PATH="$WORK/stub:$PATH" \
    "${@:2}" bash "$ROOT/scripts/changed-files.sh" 2>&1
}

log=$(run_changed pr.json) || fail "pull request: $log"
list=$(output_of list)
assert_eq 101 "$(wc -l <"$list" | tr -d ' ')" pagination
assert_contains "$(cat "$list")" "java dir/A.java" filename
assert_contains "$(cat "$WORK/args")" "https://api.github.test/repos/o/r/pulls/7/files?per_page=100&page=2" url
assert_not_contains "$log$(cat "$WORK/args")" s3cret "token not printed or passed as an argument"

run_changed push.json >/dev/null || fail "push"
assert_eq "" "$(output_of list)" "no list outside a pull request"
assert_eq "" "$(cat "$WORK/args")" "no API call"

log=$(run_changed pr.json STUB_FAIL=1) || fail "API error must not fail the job"
assert_eq "" "$(output_of list)" "no list on error"
assert_contains "$log" "pull-requests: read" hint
finish
