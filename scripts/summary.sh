#!/usr/bin/env bash
# Writes the job summary and the finding counts. Only fixed text and numbers go into it.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"
. "${BASH_SOURCE[0]%/*}/lib/findings.sh"

declare -A count=([critical]=0 [high]=0 [medium]=0 [low]=0 [info]=0)
declare -A per_level=([error]=0 [warning]=0 [notice]=0)
total=0
findings=$(findings_list "$SARIF_FILE")
while IFS=$'\t' read -r severity _; do
  [ -n "$severity" ] || continue
  count[$severity]=$((count[$severity] + 1))
  annotation_level "$severity"
  per_level[$REPLY]=$((per_level[$REPLY] + 1))
  total=$((total + 1))
done <<<"$findings"

left_out=$(run_total "$SARIF_FILE" findings_left_out)
incomplete=$(run_total "$SARIF_FILE" incomplete_files)

{
  echo "## Torvon/Scan"
  echo
  if [ "$total" -eq 0 ]; then
    echo "No findings were reported. A scan only covers what its rules and supported languages detect."
  else
    echo "| Severity | Findings |"
    echo "|---|---|"
    for severity in critical high medium low info; do
      echo "| ${severity^} | ${count[$severity]} |"
    done
    echo "| **Total** | **$total** |"
  fi
  echo
  if [ "${NO_FILES_ANALYZED:-false}" = true ]; then
    echo "> **Warning:** No source files were analyzed. Check the \`path\`, \`exclude\` and \`lang\` inputs and the checkout step."
    echo
  fi
  [ "$left_out" -eq 0 ] || echo "- $left_out findings were left out of the report by the CLI."
  [ "$incomplete" -eq 0 ] || echo "- $incomplete files were not fully analyzed."
  for level in error warning notice; do
    if [ "${per_level[$level]}" -gt "$ANNOTATION_CAP" ]; then
      echo "- The annotation list is partial: GitHub shows a limited number per step."
      break
    fi
  done
  case "${UPLOAD_OUTCOME:-}" in
    success) echo "- Findings were uploaded to code scanning." ;;
    skipped) echo "- Code scanning upload is turned off (\`upload-sarif: false\`)." ;;
    failure)
      echo "- Code scanning upload was skipped because it did not succeed. Likely causes: code scanning"
      echo "  is not available for this repository, \`security-events: write\` is missing, or the pull request"
      echo "  comes from a fork. The upload step log has the reason."
      ;;
  esac
} >>"$GITHUB_STEP_SUMMARY"

set_output findings "$total"
for severity in critical high medium low info; do
  set_output "$severity" "${count[$severity]}"
done
