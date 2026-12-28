#!/usr/bin/env bash
# Runs `scan endpoint` once and records its result. Exit 0 and 1 succeed here; gate.sh decides.
# The scanner's output is never printed: it can hold values sent by a server.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

# The inputs decide: no TORVON_* variable of the workflow reaches the scanner.
for name in "${!TORVON_@}"; do
  unset "$name"
done

out=$(mktemp -d "$RUNNER_TEMP/torvon-endpoint.XXXXXX")

args=(scan endpoint "--targets=$SCAN_TARGETS" "--format=cbom,json,text,html" "--out=$(native_path "$out")"
  "--fail-on=${SCAN_FAIL_ON:-none}" -q)
[ "${SCAN_STRICT:-false}" != true ] || args+=(--strict)
[ -z "${SCAN_TIMEOUT:-}" ] || args+=("--timeout=$SCAN_TIMEOUT")
[ -z "${SCAN_CONCURRENCY:-}" ] || args+=("--concurrency=$SCAN_CONCURRENCY")
[ -z "${SCAN_CA_FILE:-}" ] || args+=("--ca-file=$SCAN_CA_FILE")

code=0
# The paths are already native: Git Bash must not rewrite any argument.
MSYS2_ARG_CONV_EXCL='*' "$SCAN_BIN" "${args[@]}" >/dev/null 2>&1 || code=$?

[ "$code" -le 1 ] ||
  die "The scan failed (scanner exit code $code). Its output is not printed because it can hold values sent by a server. Check the targets and ca-file inputs."

reports=(cbom-file:torvon.cbom.json json-file:torvon.findings.json
  text-file:torvon-report.txt html-file:torvon-report.html)
for report in "${reports[@]}"; do
  [ -f "$out/${report#*:}" ] || die "The scanner did not write ${report#*:}."
done

set_output exit-code "$code"
for report in "${reports[@]}"; do
  set_output "${report%%:*}" "$(native_path "$out/${report#*:}")"
done
