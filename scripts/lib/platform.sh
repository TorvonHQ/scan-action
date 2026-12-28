# shellcheck shell=bash
# Runner platform to CLI release asset. A new platform is one more case here.

# Stops on an unsupported platform. Needs lib/output.sh.
platform_require() { # runner-os runner-arch
  platform_select "$1" "$2" ||
    die "Unsupported platform: $1 $2. Use a Linux or Windows x86_64 runner."
}

# Sets ASSET and BINARY.
# shellcheck disable=SC2034
platform_select() { # runner-os runner-arch
  case "$1/$2" in
    Linux/X64)
      ASSET=torvon-x86_64-unknown-linux-musl.tar.gz
      BINARY=torvon
      ;;
    Windows/X64)
      ASSET=torvon-x86_64-pc-windows-msvc.zip
      BINARY=torvon.exe
      ;;
    *)
      return 1
      ;;
  esac
}
