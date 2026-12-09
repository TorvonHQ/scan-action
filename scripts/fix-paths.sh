#!/usr/bin/env bash
# The CLI writes SARIF paths relative to the scanned folder; make them relative to the repository.
set -euo pipefail

prefix=${PATH_PREFIX:-}
[ -n "$prefix" ] || exit 0

percent_encode() { # path
  local LC_ALL=C text=$1 i char code
  for ((i = 0; i < ${#text}; i++)); do
    char=${text:i:1}
    case "$char" in
      [A-Za-z0-9._~/-]) printf '%s' "$char" ;;
      *)
        printf -v code '%d' "'$char"
        printf '%%%02X' "$((code & 255))"
        ;;
    esac
  done
}

rewritten=$(mktemp)
jq --arg prefix "$(percent_encode "$prefix")/" '
  (.runs[].results[]?.locations[]?.physicalLocation.artifactLocation | select(.uri != null) | .uri)
    |= $prefix + .
' "$SARIF_FILE" >"$rewritten"
mv "$rewritten" "$SARIF_FILE"
