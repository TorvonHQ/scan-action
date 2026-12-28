#!/usr/bin/env bash
# Counts the findings of the json report, writes the job summary and the count outputs.
# Only fixed text, rule ids and numbers leave this script.
# The backticks are literal Markdown.
# shellcheck disable=SC2016
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"

# One `kind name number` line per count. `\A` and `\z` anchor the whole value, not one line.
counts=$(jq -r '
  def severity: (.severity | if . == "informational" then "info" else . end) as $s
    | if ["critical", "high", "medium", "low", "info"] | index($s) then $s else "info" end;
  def rule: .ruleId | if type == "string" and test("\\A[A-Za-z0-9._-]+\\z") then . else "unknown" end;
  [.targets[].findings[]] as $found
  | "total - \(.targets | length)",
    "measured - \([.targets[] | select(.status == "ok")] | length)",
    "chain - \([.targets[] | select(.validation.result == "invalid")] | length)",
    "findings - \($found | length)",
    (("critical", "high", "medium", "low", "info") as $s
      | "severity \($s) \([$found[] | select(severity == $s)] | length)"),
    ($found | group_by(rule)[] | "rule \(.[0] | rule) \(length)")
' "$JSON_FILE" | tr -d '\r')

declare -A count=()
rules=()
while read -r kind name number; do
  case "$kind" in
    total | measured | chain | findings) count[$kind]=$number ;;
    severity) count[$name]=$number ;;
    rule) rules+=("| \`$name\` | $number |") ;;
  esac
done <<<"$counts"

{
  echo "## Torvon/Scan endpoint"
  echo
  echo "| Targets | Count |"
  echo "|---|---|"
  echo "| Targets | ${count[total]} |"
  echo "| Measured | ${count[measured]} |"
  echo "| Not measured | $((count[total] - count[measured])) |"
  echo
  if [ "${count[measured]}" -eq 0 ]; then
    echo "> **Warning:** Nothing was measured. This run says nothing about the targets."
  else
    if [ "${count[findings]}" -eq 0 ]; then
      echo "No findings were reported for the measured targets. This does not show that an endpoint is safe."
    else
      echo "| Severity | Findings |"
      echo "|---|---|"
      for severity in critical high medium low info; do
        echo "| ${severity^} | ${count[$severity]} |"
      done
      echo "| **Total** | **${count[findings]}** |"
      echo
      echo "| Rule | Findings |"
      echo "|---|---|"
      printf '%s\n' "${rules[@]}"
    fi
    echo
    echo "Targets whose certificate chain did not validate: ${count[chain]}"
  fi
  echo
} >>"$GITHUB_STEP_SUMMARY"

set_output findings "${count[findings]}"
for severity in critical high medium low info; do
  set_output "$severity" "${count[$severity]}"
done
set_output targets-total "${count[total]}"
set_output targets-measured "${count[measured]}"
