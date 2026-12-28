#!/usr/bin/env bash
# Validates the inputs of the endpoint action before anything is downloaded or contacted.
# Writes the outputs `targets` and `ca-file`. No line of the targets file is ever printed.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"
. "${BASH_SOURCE[0]%/*}/lib/platform.sh"

# First, so that another platform gets this message and not a confusing one from a tool below.
platform_require "${RUNNER_OS:-unknown}" "${RUNNER_ARCH:-unknown}"

bad() { die "Configuration error: $1"; }

workspace=$(cd -- "$GITHUB_WORKSPACE" && pwd -P)

# Sets REPLY to the resolved path of a regular file inside the workspace. Links are followed
# first, so a link that leaves the workspace is refused.
resolve_file() { # input-name value
  local path dir
  path=$(cd -- "$workspace" && realpath -e -- "$2" 2>/dev/null) || bad "$1: the file was not found."
  [ -f "$path" ] || bad "$1: not a file."
  dir=$(cd -- "${path%/*}" && pwd -P)
  case "$dir/" in
    "$workspace"/*) REPLY="$dir/${path##*/}" ;;
    *) bad "$1: the file is outside the workspace." ;;
  esac
}

version=${ENDPOINT_VERSION:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] ||
  bad "version must be MAJOR.MINOR.PATCH, 0.1.3 or later."
[ "$(printf '%s\n' 0.1.3 "${version%%-*}" | sort -V | head -n 1)" = 0.1.3 ] ||
  bad "version $version has no endpoint scan. Use 0.1.3 or later."

case "${ENDPOINT_FAIL_ON:-none}" in
  critical | high | medium | low | info | none) ;;
  *) bad "fail-on must be critical, high, medium, low, info or none." ;;
esac
case "${ENDPOINT_STRICT:-false}" in
  true | false) ;;
  *) bad "strict must be true or false." ;;
esac
case "${ENDPOINT_UPLOAD:-false}" in
  true | false) ;;
  *) bad "upload-artifacts must be true or false." ;;
esac

# The digit limits keep the arithmetic from overflowing.
timeout=${ENDPOINT_TIMEOUT:-}
if [ -n "$timeout" ]; then
  [[ $timeout =~ ^([0-9]{1,8})(ms|s|m)$ ]] ||
    bad "timeout must be a whole number and a unit, such as 500ms, 5s or 2m."
  value=$((10#${BASH_REMATCH[1]}))
  case "${BASH_REMATCH[2]}" in
    ms) max=86400000 ;;
    s) max=86400 ;;
    m) max=1440 ;;
  esac
  { [ "$value" -gt 0 ] && [ "$value" -le "$max" ]; } ||
    bad "timeout must be above zero and at most one day."
fi

concurrency=${ENDPOINT_CONCURRENCY:-}
if [ -n "$concurrency" ]; then
  { [[ $concurrency =~ ^[0-9]{1,9}$ ]] && [ $((10#$concurrency)) -ge 1 ]; } ||
    bad "concurrency must be a whole number of at least 1."
fi

retention=${ENDPOINT_RETENTION_DAYS:-}
if [ -n "$retention" ]; then
  { [[ $retention =~ ^[1-9][0-9]{0,2}$ ]] && [ "$retention" -le 400 ]; } ||
    bad "retention-days must be a whole number from 1 to 400."
fi

[ -n "${ENDPOINT_TARGETS:-}" ] || bad "targets is required: the path of a targets file."
resolve_file targets "$ENDPOINT_TARGETS"
targets=$REPLY
# `grep -c` reads the whole input, so no earlier command is stopped by a closed pipe.
lines=$(LC_ALL=C sed '1s/^\xEF\xBB\xBF//' "$targets" | tr -d '\r' | grep -cvE '^[[:space:]]*(#|$)' || true)
[ "$lines" -gt 0 ] || bad "targets: the file has no target, only blank lines or comments."

ca_file=""
if [ -n "${ENDPOINT_CA_FILE:-}" ]; then
  resolve_file ca-file "$ENDPOINT_CA_FILE"
  ca_file=$(native_path "$REPLY")
fi

set_output targets "$(native_path "$targets")"
set_output ca-file "$ca_file"
