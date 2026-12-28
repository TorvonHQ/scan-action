#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

mkdir -p "$WORK/ws/sub dir" "$WORK/outside" "$WORK/ws/folder"
printf '# hosts\n\nsecret-host.example\n' >"$WORK/ws/hosts.txt"
printf 'a.example sni=b.example\r\n' >"$WORK/ws/sub dir/crlf hosts.txt"
printf '\xef\xbb\xbf# only a comment\r\n\r\n   \r\n  # another\r\n' >"$WORK/ws/comments.txt"
printf 'a.example\n' >"$WORK/outside/hosts.txt"
printf 'pem\n' >"$WORK/ws/ca.pem"

export GITHUB_OUTPUT="$WORK/out"
run_inputs() { # extra env assignments
  : >"$GITHUB_OUTPUT"
  env GITHUB_WORKSPACE="$WORK/ws" ENDPOINT_TARGETS=hosts.txt ENDPOINT_VERSION=0.2.0 \
    RUNNER_OS=Linux RUNNER_ARCH=X64 "$@" \
    bash "$ROOT/scripts/endpoint-inputs.sh" 2>&1
}
rejects() { # input-name env-assignment
  local log
  log=$(run_inputs "$2") && fail "[$2] must fail"
  assert_contains "$log" "Configuration error" "[$2] message"
  assert_contains "$log" "$1" "[$2] names the input"
  assert_not_contains "$log" "secret-host" "[$2] prints no target"
}

log=$(run_inputs) || fail "valid inputs: $log"
assert_contains "$(output_of targets)" "/ws/hosts.txt" "resolved targets path"
assert_eq "" "$(output_of ca-file)" "no ca-file"
run_inputs "ENDPOINT_TARGETS=sub dir/crlf hosts.txt" >/dev/null || fail "CRLF file with spaces"

rejects targets ENDPOINT_TARGETS=
rejects targets ENDPOINT_TARGETS=missing.txt
rejects targets ENDPOINT_TARGETS=folder
rejects targets ENDPOINT_TARGETS=../outside/hosts.txt
rejects targets "ENDPOINT_TARGETS=$WORK/outside/hosts.txt"
rejects targets ENDPOINT_TARGETS=comments.txt
rejects targets ENDPOINT_TARGETS=secret-host.example
ln -s "$WORK/outside/hosts.txt" "$WORK/ws/link.txt" 2>/dev/null
[ ! -L "$WORK/ws/link.txt" ] || rejects targets ENDPOINT_TARGETS=link.txt

for version in 0.1.2 0.0.9 latest 1.0 ""; do
  rejects version "ENDPOINT_VERSION=$version"
  assert_contains "$(run_inputs "ENDPOINT_VERSION=$version")" "0.1.3" "version [$version] says the minimum"
done
for version in 0.1.3 0.10.0 1.0.0; do
  run_inputs "ENDPOINT_VERSION=$version" >/dev/null || fail "version $version"
done

log=$(run_inputs RUNNER_OS=macOS RUNNER_ARCH=ARM64) && fail "macOS must fail"
assert_contains "$log" "Unsupported platform: macOS ARM64" platform

for level in critical high medium low info none; do
  run_inputs ENDPOINT_FAIL_ON=$level >/dev/null || fail "fail-on $level"
done
rejects fail-on ENDPOINT_FAIL_ON=nope
for value in true false; do run_inputs ENDPOINT_STRICT=$value >/dev/null || fail "strict $value"; done
rejects strict ENDPOINT_STRICT=yes

log=$(run_inputs ENDPOINT_CA_FILE=ca.pem) || fail "ca-file: $log"
assert_contains "$(output_of ca-file)" "/ws/ca.pem" "resolved ca-file path"
for bad in missing.pem folder ../outside/hosts.txt; do rejects ca-file "ENDPOINT_CA_FILE=$bad"; done

for value in 500ms 5s 2m 1440m 86400s ""; do
  run_inputs "ENDPOINT_TIMEOUT=$value" >/dev/null || fail "timeout [$value]"
done
for value in 5 0s 0ms 2h 1.5s "1 s" -1s 1441m 86401s 99999999999999999999s s; do
  rejects timeout "ENDPOINT_TIMEOUT=$value"
done
for value in 1 4 1000 ""; do
  run_inputs "ENDPOINT_CONCURRENCY=$value" >/dev/null || fail "concurrency [$value]"
done
for value in 0 -1 a 1.5 99999999999999999999; do rejects concurrency "ENDPOINT_CONCURRENCY=$value"; done

for value in true false; do run_inputs ENDPOINT_UPLOAD=$value >/dev/null || fail "upload $value"; done
rejects upload-artifacts ENDPOINT_UPLOAD=yes
for value in 1 90 400 ""; do
  run_inputs "ENDPOINT_RETENTION_DAYS=$value" >/dev/null || fail "retention [$value]"
done
for value in 0 401 -1 a 1.5 9999999999999999999; do
  rejects retention-days "ENDPOINT_RETENTION_DAYS=$value"
done
finish
