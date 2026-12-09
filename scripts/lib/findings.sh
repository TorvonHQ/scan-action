# shellcheck shell=bash
# SARIF to the normalized finding list that every reporter reads.

# Annotations of each level that GitHub displays for one step.
# shellcheck disable=SC2034
ANNOTATION_CAP=10

# Prints one line per finding, most severe first:
# severity <TAB> uri (percent-encoded) <TAB> line <TAB> rule <TAB> message
# Empty fields become "-" so that `read` keeps the columns.
findings_list() { # sarif-file
  jq -r '
    def rank: {"critical": 0, "high": 1, "medium": 2, "low": 3, "info": 4};
    def field: tostring | gsub("[[:cntrl:]]"; " ") | if . == "" then "-" else . end;
    [ .runs[].results[]?
      | .locations[0].physicalLocation as $at
      | { severity: ((.properties.severity // "info") as $s | if rank | has($s) then $s else "info" end),
          uri: ($at.artifactLocation.uri // "" | field),
          line: ($at.region.startLine // 1),
          rule: (.ruleId // "" | field),
          message: (.message.text // "" | field) } ]
    | sort_by([rank[.severity], .uri, .line])
    | .[] | [.severity, .uri, (.line | tostring), .rule, .message] | join("\t")
  ' "$1" | tr -d '\r'
}

# Sum of a numeric run property.
run_total() { # sarif-file property
  jq --arg key "$2" '[.runs[].properties[$key] // 0] | add // 0' "$1" | tr -d '\r'
}

# Sets REPLY to the percent-decoded uri, without a subshell.
uri_decode() { # uri
  local escaped=${1//\\/\\\\}
  printf -v REPLY '%b' "${escaped//%/\\x}"
}

# Sets REPLY to the annotation level for a severity.
annotation_level() { # severity
  case "$1" in
    critical | high) REPLY=error ;;
    medium | low) REPLY=warning ;;
    *) REPLY=notice ;;
  esac
}
