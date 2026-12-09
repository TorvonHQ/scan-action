#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/assert.sh"
. "$ROOT/scripts/lib/platform.sh"

platform_select Linux X64
assert_eq "torvon-x86_64-unknown-linux-musl.tar.gz torvon" "$ASSET $BINARY" linux
platform_select Windows X64
assert_eq "torvon-x86_64-pc-windows-msvc.zip torvon.exe" "$ASSET $BINARY" windows
platform_select macOS ARM64 && fail "unsupported platform must fail"
finish
