# shellcheck shell=bash
# Runner platform to CLI release asset. A new platform is one more case here.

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
