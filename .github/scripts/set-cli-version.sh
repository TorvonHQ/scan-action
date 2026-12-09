#!/usr/bin/env bash
# Sets the default Torvon CLI version, if the given one is newer. Run from the repository root.
# The last line printed is `changed` or `unchanged`.
set -euo pipefail

new=${1:-}
[[ $new =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Invalid CLI version: '$new'. Expected a stable MAJOR.MINOR.PATCH."
  exit 2
}

current=$(sed -n '/^  version:/,/default:/ s/.*default: "\([0-9.]*\)".*/\1/p' action.yml)
[ -n "$current" ] || {
  echo "Could not read the current CLI version from action.yml."
  exit 2
}

newest=$(printf '%s\n%s\n' "$current" "$new" | sort -V | tail -n 1)
if [ "$new" = "$current" ] || [ "$newest" != "$new" ]; then
  echo unchanged
  exit 0
fi

sed -i "/^  version:/,/default:/ s/default: \"$current\"/default: \"$new\"/" action.yml
for file in README.md specs/001-scan-action-v1/contracts/action.md; do
  sed -i "s/^| \`version\` | \`[0-9.]*\` |/| \`version\` | \`$new\` |/" "$file"
done
echo changed
