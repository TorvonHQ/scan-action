#!/usr/bin/env bash
# Writes the output `name`: the requested artifact name, or a unique one.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

name=${REPORT_ARTIFACT_NAME:-}
# Quoting each character keeps the pattern readable.
# shellcheck disable=SC1001
case "$name" in
  *[\"\:\<\>\|\*\?\\\/]* | *$'\n'* | *$'\r'*)
    die "Configuration error: artifact-name contains a character that artifact names do not allow."
    ;;
  "") name="torvon-reports-${GITHUB_JOB:-job}-${RUNNER_OS:-os}-$RANDOM$RANDOM" ;;
esac
set_output name "$name"
