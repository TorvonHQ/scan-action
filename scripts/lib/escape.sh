# shellcheck shell=bash
# Escaping for GitHub workflow commands, so scanned content stays plain text.

escape_data() { # text
  local text=${1//'%'/%25}
  text=${text//$'\r'/%0D}
  printf '%s' "${text//$'\n'/%0A}"
}

escape_property() { # text
  local text
  text=$(escape_data "$1")
  text=${text//:/%3A}
  printf '%s' "${text//,/%2C}"
}
