#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"

mkdir -p "$WORK/release" "$WORK/stub" "$WORK/tmp"
printf '#!/bin/sh\necho stub\n' >"$WORK/release/torvon"
asset=torvon-x86_64-unknown-linux-musl.tar.gz
(cd "$WORK/release" && tar -czf "$asset" torvon)

cat >"$WORK/stub/curl" <<'STUB'
#!/usr/bin/env bash
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift ;;
    https://*) url=$1 ;;
  esac
  shift
done
echo "$url" >>"$RELEASE/urls"
cp "$RELEASE/${url##*/}" "$out" 2>/dev/null || exit 22
STUB
chmod +x "$WORK/stub/curl"

run_install() { # version
  : >"$WORK/out"
  rm -rf "${WORK:?}/tmp"/*
  GITHUB_OUTPUT="$WORK/out" RUNNER_TEMP="$WORK/tmp" RUNNER_OS=Linux RUNNER_ARCH=X64 \
    TORVON_ACTION_VERSION="$1" RELEASE="$WORK/release" PATH="$WORK/stub:$PATH" \
    bash "$ROOT/scripts/install.sh" 2>&1
}
export GITHUB_OUTPUT="$WORK/out"
good_sums() { (cd "$WORK/release" && sha256sum "$asset" >SHA256SUMS); }

good_sums
log=$(run_install 0.1.0) || fail "install should succeed: $log"
bin=$(output_of bin)
[ -f "$bin" ] || fail "binary output missing: [$bin]"
assert_contains "$(cat "$WORK/release/urls")" "https://github.com/TorvonHQ/torvon/releases/download/v0.1.0/$asset" url

printf '%064d  %s\n' 0 "$asset" >"$WORK/release/SHA256SUMS"
log=$(run_install 0.1.0) && fail "mismatch must fail"
assert_contains "$log" "Checksum verification failed" mismatch
assert_eq "" "$(output_of bin)" "no bin on mismatch"
assert_eq "" "$(find "$WORK/tmp" -name torvon)" "nothing extracted on mismatch"

echo "deadbeef  other" >"$WORK/release/SHA256SUMS"
log=$(run_install 0.1.0) && fail "missing line must fail"
assert_contains "$log" "has no entry for $asset" "missing line"

good_sums
for bad in "latest" "0.1" "0.1.0/../../x" ""; do
  log=$(run_install "$bad") && fail "version [$bad] must fail"
  assert_contains "$log" "Invalid CLI version" "version [$bad]"
done

rm "$WORK/release/$asset"
log=$(run_install 9.9.9) && fail "download failure must fail"
assert_contains "$log" "Download failed" download

log=$(PATH="$WORK/nothing" RUNNER_OS=Linux RUNNER_ARCH=X64 TORVON_ACTION_VERSION=0.1.0 "$BASH" "$ROOT/scripts/install.sh" 2>&1) && fail "missing tool must fail"
assert_contains "$log" "Required tool not found" tool

# Windows: the zip must be extracted even when unzip is not usable.
case "$(uname -s)" in
  MINGW* | MSYS*)
    zip=torvon-x86_64-pc-windows-msvc.zip
    cp "$WORK/release/torvon" "$WORK/release/torvon.exe" 2>/dev/null ||
      printf 'stub\n' >"$WORK/release/torvon.exe"
    (cd "$WORK/release" && "$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -a -cf "$zip" torvon.exe &&
      sha256sum "$zip" >SHA256SUMS)
    printf '#!/bin/sh\nexit 127\n' >"$WORK/stub/unzip"
    chmod +x "$WORK/stub/unzip"
    : >"$WORK/out"
    log=$(RUNNER_TEMP="$WORK/tmp" RUNNER_OS=Windows RUNNER_ARCH=X64 TORVON_ACTION_VERSION=0.1.0 \
      RELEASE="$WORK/release" PATH="$WORK/stub:$PATH" bash "$ROOT/scripts/install.sh" 2>&1) ||
      fail "Windows install should succeed without unzip: $log"
    [ -f "$(cygpath -u "$(output_of bin)")" ] || fail "Windows binary output missing"
    ;;
esac

log=$(PATH="$WORK/nothing" RUNNER_OS=macOS RUNNER_ARCH=ARM64 TORVON_ACTION_VERSION=0.1.0 "$BASH" "$ROOT/scripts/install.sh" 2>&1)
assert_contains "$log" "Unsupported platform: macOS ARM64" "platform is checked before tools"
finish
