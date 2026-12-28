#!/usr/bin/env bash
# Sets the default Torvon CLI version, if the given one is newer. Run from the repository root.
# The last line printed is `changed` or `unchanged`.
set -euo pipefail

new=${1:-}
[[ $new =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Invalid CLI version: '$new'. Expected a stable MAJOR.MINOR.PATCH."
  exit 2
}

changed=()
for action in action.yml endpoint/action.yml; do
  current=$(sed -n '/^  version:/,/default:/ s/.*default: "\([0-9.]*\)".*/\1/p' "$action")
  [ -n "$current" ] || {
    echo "Could not read the current CLI version from $action."
    exit 2
  }
  newest=$(printf '%s\n%s\n' "$current" "$new" | sort -V | tail -n 1)
  if [ "$new" = "$current" ] || [ "$newest" != "$new" ]; then
    continue
  fi
  sed -i "/^  version:/,/default:/ s/default: \"$current\"/default: \"$new\"/" "$action"
  changed+=("$action")
done

if [ "${#changed[@]}" -eq 0 ]; then
  echo unchanged
  exit 0
fi

for file in README.md specs/001-scan-action-v1/contracts/action.md; do
  sed -i "s/^| \`version\` | \`[0-9.]*\` |/| \`version\` | \`$new\` |/" "$file"
done
echo changed
