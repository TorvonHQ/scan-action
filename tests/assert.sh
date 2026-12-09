# shellcheck shell=bash
# Small assertions shared by the tests. Source this file, then call `finish` at the end.

# shellcheck disable=SC2034
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
FAILURES=0

fail() {
  echo "  FAIL: $1"
  FAILURES=$((FAILURES + 1))
}

assert_eq() { # expected actual label
  [ "$1" = "$2" ] || fail "$3: expected [$1], got [$2]"
}

assert_contains() { # haystack needle label
  case "$1" in
    *"$2"*) ;;
    *) fail "$3: [$2] not found in [$1]" ;;
  esac
}

assert_not_contains() { # haystack needle label
  case "$1" in
    *"$2"*) fail "$3: [$2] should not appear" ;;
  esac
}

# Value of a step output written to $GITHUB_OUTPUT.
output_of() {
  sed -n "s/^$1=//p" "$GITHUB_OUTPUT"
}

finish() {
  [ "$FAILURES" -eq 0 ]
}
