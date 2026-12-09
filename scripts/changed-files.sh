#!/usr/bin/env bash
# Writes the output `list`: a file with the paths changed by the pull request, or empty.
# Never fails the job: without the list, annotations are ordered by severity only.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

number=$(jq -r '.pull_request.number // empty' "$GITHUB_EVENT_PATH" | tr -d '\r')
if ! [[ $number =~ ^[0-9]+$ ]]; then
  set_output list ""
  exit 0
fi

list=$(mktemp "$RUNNER_TEMP/torvon-changed.XXXXXX")
url="$GITHUB_API_URL/repos/$GITHUB_REPOSITORY/pulls/$number/files?per_page=100"

# The API returns at most 3000 files: 30 pages of 100.
for page in {1..30}; do
  # The token goes through stdin so it never appears in a process argument.
  if ! body=$(printf 'header = "Authorization: Bearer %s"\n' "${GH_TOKEN:-}" |
    curl --config - --proto '=https' -fsSL --retry 3 -H 'Accept: application/vnd.github+json' "$url&page=$page") ||
    ! names=$(jq -r '.[].filename' <<<"$body" | tr -d '\r'); then
    echo "Could not read the changed files of the pull request. Grant 'pull-requests: read' to annotate them first."
    set_output list ""
    exit 0
  fi
  [ -z "$names" ] || printf '%s\n' "$names" >>"$list"
  [ "$(jq 'length' <<<"$body" | tr -d '\r')" -eq 100 ] || break
done

set_output list "$(native_path "$list")"
