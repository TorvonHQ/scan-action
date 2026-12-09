# shellcheck shell=bash
# Step outputs, error messages and paths.

die() { # message [exit-code]
  . "${BASH_SOURCE[0]%/*}/escape.sh"
  printf '::error::%s\n' "$(escape_data "$1")"
  exit "${2:-2}"
}

# A newline in a value would let it define other outputs.
set_output() { # name value
  case "$2" in
    *$'\n'* | *$'\r'*) die "Configuration error: output '$1' contains a line break." ;;
  esac
  printf '%s=%s\n' "$1" "$2" >>"$GITHUB_OUTPUT"
}

# A path that other actions understand (Git Bash paths do not work outside Bash).
native_path() { # path
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -m "$1"
  else
    printf '%s' "$1"
  fi
}
