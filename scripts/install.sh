#!/usr/bin/env bash
# Downloads the Torvon CLI, checks its SHA256 and writes the output `bin`.
set -euo pipefail
. "${BASH_SOURCE[0]%/*}/lib/output.sh"
. "${BASH_SOURCE[0]%/*}/lib/platform.sh"

version=${TORVON_ACTION_VERSION:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] ||
  die "Invalid CLI version: '$version'. Expected MAJOR.MINOR.PATCH, for example 0.1.0."

platform_select "${RUNNER_OS:-unknown}" "${RUNNER_ARCH:-unknown}" ||
  die "Unsupported platform: ${RUNNER_OS:-unknown} ${RUNNER_ARCH:-unknown}. Use a Linux or Windows x86_64 runner."

tools=(curl jq sha256sum tar grep)
for tool in "${tools[@]}"; do
  command -v "$tool" >/dev/null 2>&1 || die "Required tool not found: $tool"
done

dir=$(mktemp -d "$RUNNER_TEMP/torvon-cli.XXXXXX")
cd "$dir"
base="https://github.com/TorvonHQ/torvon/releases/download/v$version"
for file in "$ASSET" SHA256SUMS; do
  curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$file" "$base/$file" ||
    die "Download failed: $base/$file. Check that version $version exists."
done

line=$(tr -d '\r' <SHA256SUMS | grep -E "^[0-9a-f]{64} [ *]${ASSET//./\\.}\$") ||
  die "SHA256SUMS has no entry for $ASSET."
printf '%s\n' "$line" | sha256sum -c - >/dev/null || die "Checksum verification failed for $ASSET."

case "$ASSET" in
  # Git Bash's tar cannot read zip files and not every runner has unzip. Windows' own tar can.
  *.zip) "$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -xf "$ASSET" "$BINARY" ;;
  *) tar -xzf "$ASSET" "$BINARY" ;;
esac
chmod +x "$BINARY"
set_output bin "$(native_path "$dir/$BINARY")"
