#!/usr/bin/env bash
# Emits annotations: files changed by the pull request first, then the rest, by severity.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/findings.sh"
. "${BASH_SOURCE[0]%/*}/lib/escape.sh"

declare -A changed=()
if [ -n "${CHANGED_FILES:-}" ] && [ -f "$CHANGED_FILES" ]; then
  while IFS= read -r name; do
    [ -z "$name" ] || changed[$name]=1
  done <"$CHANGED_FILES"
else
  echo "No list of changed files; annotations are ordered by severity only."
fi

findings=$(findings_list "$SARIF_FILE")
first=()
rest=()
while IFS=$'\t' read -r severity uri line rule message; do
  [ -n "$severity" ] || continue
  uri_decode "$uri"
  row="$severity"$'\t'"$uri"$'\t'"$line"$'\t'"$rule"$'\t'"$message"
  if [ -n "$REPLY" ] && [ -n "${changed[$REPLY]:-}" ]; then
    first+=("$row")
  else
    rest+=("$row")
  fi
done <<<"$findings"

declare -A emitted=([error]=0 [warning]=0 [notice]=0)
for row in ${first[@]+"${first[@]}"} ${rest[@]+"${rest[@]}"}; do
  IFS=$'\t' read -r severity uri line rule message <<<"$row"
  annotation_level "$severity"
  level=$REPLY
  [ "${emitted[$level]}" -lt "$ANNOTATION_CAP" ] || continue
  emitted[$level]=$((emitted[$level] + 1))

  location=""
  if [ "$uri" != "-" ] && [[ $line =~ ^[0-9]+$ ]]; then
    uri_decode "$uri"
    location="file=$(escape_property "$REPLY"),line=$line,"
  fi
  printf '::%s %stitle=%s::%s\n' "$level" "$location" \
    "$(escape_property "Torvon $severity: $rule")" "$(escape_data "$message")"
done
