#!/usr/bin/env bash
# Runs the CLI once and records its result. CLI exit 0 and 1 succeed here; gate.sh decides.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

fail_on=${SCAN_FAIL_ON:-none}
case "$fail_on" in
  critical | high | medium | low | info | none) ;;
  *) die "Configuration error: fail-on must be critical, high, medium, low, info or none, not '$fail_on'." ;;
esac

# `pwd -P` resolves links and gives both paths the same form on Linux and Windows.
workspace=$(cd -- "$GITHUB_WORKSPACE" && pwd -P)
target=$(cd -- "$workspace" && cd -- "${SCAN_PATH:-.}" 2>/dev/null && pwd -P) ||
  die "Configuration error: path '${SCAN_PATH:-.}' is not a folder."
case "$target" in
  "$workspace") prefix="" ;;
  "$workspace"/*) prefix=${target#"$workspace"/} ;;
  *) die "Configuration error: path '${SCAN_PATH:-.}' is outside the workspace." ;;
esac

# TORVON_* variables override command line options, so they would override the inputs.
for name in "${!TORVON_@}"; do
  unset "$name"
done

out=$(mktemp -d "$RUNNER_TEMP/torvon-report.XXXXXX")
log=$(mktemp "$RUNNER_TEMP/torvon-log.XXXXXX")

# CLI messages can contain file names from the repository: stop workflow commands around them.
token="torvon-$RANDOM$RANDOM$RANDOM"
echo "::stop-commands::$token"
code=0
"$SCAN_BIN" scan repo "$target" --format cbom,sarif --out "$out" --fail-on "$fail_on" >"$log" 2>&1 || code=$?
cat "$log"
echo
echo "::$token::"

[ "$code" -le 1 ] || die "The scan failed (CLI exit code $code). See the log above."
for report in torvon.sarif torvon.cbom.json; do
  [ -f "$out/$report" ] || die "The CLI did not write $report."
done

no_files=false
grep -q 'warning: 0 files analyzed' "$log" && no_files=true

set_output exit-code "$code"
set_output sarif-file "$(native_path "$out/torvon.sarif")"
set_output cbom-file "$(native_path "$out/torvon.cbom.json")"
set_output prefix "$prefix"
set_output no-files-analyzed "$no_files"
