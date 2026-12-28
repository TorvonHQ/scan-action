#!/usr/bin/env bash
# Fails the job when the fail-on or strict gate tripped, or when the endpoint scan measured
# nothing. Runs after all reporting. SCAN_STRICT and SCAN_MEASURED are set by the endpoint action.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

[ "${SCAN_MEASURED:-}" != 0 ] ||
  die "Torvon measured no target, so this run checked nothing. See the job summary." 1

[ "$SCAN_EXIT_CODE" = 1 ] || exit 0
if [ "${SCAN_STRICT:-false}" != true ]; then
  die "Torvon reported findings at or above fail-on: $SCAN_FAIL_ON. See the job summary." 1
elif [ "${SCAN_FAIL_ON:-none}" = none ]; then
  die "A target was not measured and strict is true. See the job summary." 1
fi
die "Torvon reported findings at or above fail-on: $SCAN_FAIL_ON, or a target was not measured (strict is true). See the job summary." 1
