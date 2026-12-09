#!/usr/bin/env bash
# Fails the job when the CLI reported that the fail-on gate tripped. Runs after all reporting.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

[ "$SCAN_EXIT_CODE" != 1 ] ||
  die "Torvon reported findings at or above fail-on: $SCAN_FAIL_ON. See the job summary." 1
