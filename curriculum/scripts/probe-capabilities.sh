#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# Probes which GitHub collaboration capabilities are actually available to this
# repository and organization right now. Writes a JSON document to $PROBE_JSON
# (env.sh owns that path; this script only truncates and writes it) and prints
# a human-readable table.
#
# ------------------------------------------------------------------
# HOW A ROW IS JUDGED
# ------------------------------------------------------------------
# Every row captures BOTH the command's exit status and its output, and is
# judged on the capability's VALUE, not merely on "the command did not
# crash". Four kinds of row:
#
#   presence    the command must succeed (exit 0).
#   value       the command must succeed AND print one of the expected values
#               (case-insensitive). Used where the platform reports the
#               capability's state as a value - `true`, `enabled`, ...
#   capability  the endpoint must answer at all. A 404 means "the feature
#               exists but is not configured here"; a 401/403 means the plan
#               or the token forbids it, and only that is BLOCKED.
#   enterprise  a plan-gated capability: if it answers, AVAILABLE; if the
#               platform refuses it with 403 or 404, ENTERPRISE-ONLY.
#
# Verdicts: AVAILABLE / BLOCKED / ENTERPRISE-ONLY
#
# ------------------------------------------------------------------
# ROW -> SPEC SECTION 8 FIDELITY MATRIX
# ------------------------------------------------------------------
# curriculum/enterprise-mapping.md is written from this output, so each row
# names the section 8 matrix row of the design spec it answers:
#
#   rulesets                 -> Rulesets (repo-level)
#   branch-protection        -> Branch protection
#   environments             -> Actions, environments, required reviewers, deployments
#   actions                  -> Actions, environments, required reviewers, deployments
#   secret-push-prot         -> Dependabot alerts, CodeQL, secret scanning + push protection
#   codeql                   -> Dependabot alerts, CodeQL, secret scanning + push protection
#   discussions              -> Discussions
#   code-owner-review        -> Required code-owner review          (Lab 00 verifies empirically)
#   branch-push-restrictions -> Branch push restrictions             (Lab 00 verifies empirically)
#   ruleset-bypass-lists     -> Rulesets - bypass lists              (Lab 00 verifies empirically)
#   projects                 -> Projects v2, custom fields, iterations, views
#   teams                    -> Issues, issue types, sub-issues, dependencies
#   org-rulesets             -> Rulesets - org-wide, targeting many repos
#   org-audit                -> Org audit log / audit-log streaming
#
# The three rows marked "Lab 00 verifies empirically" are the capabilities the
# design spec singles out for the learner's own Lab 00 check. They are probed
# here so the table pasted into curriculum/enterprise-mapping.md reports the
# real answer instead of a recollection.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./env.sh
# A failed source must abort the probe with env.sh's own message, not leave
# GITHUB_USER unset and die later with "PROBE_JSON: unbound variable".
source "${SCRIPT_DIR}/env.sh" || exit 1

# env.sh owns the path; the probe only truncates and writes it.
: > "$PROBE_JSON"

ROWS=()
REPO_REACHABLE=""
ORG_REACHABLE=""

# --- helpers ---------------------------------------------------------------

collapse() { # collapse <text> -> one line, runs of whitespace squeezed
  printf '%s' "$1" | tr '\n\r\t' ' ' | tr -s ' ' | sed -e 's/^ *//' -e 's/ *$//'
}

shorten() { # shorten <text> -> at most 200 characters
  printf '%s' "$1" | cut -c1-200
}

json_str() { # json_str <text> -> JSON string body (quotes/backslashes escaped)
  printf '%s' "$1" \
    | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' -e 's/\r/\\r/g' \
    | tr -d '\000-\010\013\014\016-\037'
}

repo_reachable() { # is the probed repository itself reachable?
  if [ -z "$REPO_REACHABLE" ]; then
    if gh api "repos/${REPO_SLUG}" >/dev/null 2>&1; then REPO_REACHABLE=yes; else REPO_REACHABLE=no; fi
  fi
  [ "$REPO_REACHABLE" = "yes" ]
}

org_reachable() { # is the probed organization itself reachable?
  if [ -z "$ORG_REACHABLE" ]; then
    if gh api "orgs/${ORG}" >/dev/null 2>&1; then ORG_REACHABLE=yes; else ORG_REACHABLE=no; fi
  fi
  [ "$ORG_REACHABLE" = "yes" ]
}

value_is() { # value_is <got> <expected|expected|...>
  local got e
  got="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  while IFS= read -r e; do
    [ -z "$e" ] && continue
    e="$(printf '%s' "$e" | tr '[:upper:]' '[:lower:]')"
    if [ "$got" = "$e" ]; then return 0; fi
  done <<EOF
$(printf '%s' "$2" | tr '|' '\n')
EOF
  return 1
}

emit() { # emit <key> <label> <verdict> <value>
  local key="$1" label="$2" verdict="$3" value="$4"
  printf '%-36s %-16s %s\n' "$label" "$verdict" "$(printf '%s' "$value" | cut -c1-70)"
  ROWS+=("{\"key\":\"$(json_str "$key")\",\"label\":\"$(json_str "$label")\",\"value\":\"$(json_str "$value")\",\"verdict\":\"$(json_str "$verdict")\"}")
}

probe_row() { # probe_row <key> <label> <kind> <expected> <gate> <command...>
  local key="$1" label="$2" kind="$3" expected="$4" gate="$5"
  shift 5
  local raw="" rc=0 http="" first="" value="" verdict="BLOCKED"

  # The target itself must be reachable before a capability verdict means
  # anything: a 404 from a repository that does not exist yet is not a
  # statement about the platform.
  case "$gate" in
    repo)
      if ! repo_reachable; then
        emit "$key" "$label" "BLOCKED" "repository ${REPO_SLUG} is not reachable"
        return 0
      fi
      ;;
    org)
      if ! org_reachable; then
        emit "$key" "$label" "BLOCKED" "organization ${ORG} is not reachable"
        return 0
      fi
      ;;
  esac

  raw="$("$@" 2>&1)" || rc=$?
  if [[ "$raw" =~ \(HTTP\ ([0-9]{3})\) ]]; then http="${BASH_REMATCH[1]}"; fi
  first="$(printf '%s' "$raw" | head -n 1)"
  first="$(collapse "$first")"

  case "$kind" in
    presence)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        value="reachable"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
    value)
      if [ "$rc" -ne 0 ]; then
        verdict="BLOCKED"
        value="$(shorten "$first")"
      elif [ -z "$first" ]; then
        verdict="BLOCKED"
        value="(no value reported)"
      elif value_is "$first" "$expected"; then
        verdict="AVAILABLE"
        value="$first"
      else
        verdict="BLOCKED"
        value="$first"
      fi
      ;;
    capability)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        case "$first" in
          true | false) value="reachable ($first)" ;;
          *)
            if printf '%s' "$first" | grep -Eq '^[A-Za-z0-9._-]{1,40}$'; then
              value="reachable ($first)"
            else
              value="reachable"
            fi
            ;;
        esac
      elif [ "$http" = "404" ]; then
        # The endpoint answered: the feature exists but is not configured here.
        verdict="AVAILABLE"
        value="reachable, not configured (HTTP 404)"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
    enterprise)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        value="reachable"
      elif [ "$http" = "403" ] || [ "$http" = "404" ]; then
        verdict="ENTERPRISE-ONLY"
        value="paid plan required (HTTP ${http})"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
  esac

  emit "$key" "$label" "$verdict" "$value"
}

printf '%-36s %-16s %s\n' "CAPABILITY" "VERDICT" "VALUE"
printf '%s\n' "--------------------------------------------------------------------------------"

# Repository-level capabilities.
probe_row rulesets                 "rulesets API (repo level)"        presence   ""         repo gh api "repos/${REPO_SLUG}/rulesets"
probe_row branch-protection        "branch protection"                 capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection"
probe_row environments             "environments (repo level)"         presence   ""         repo gh api "repos/${REPO_SLUG}/environments"
probe_row actions                  "actions enabled"                   value      "true"     repo gh api "repos/${REPO_SLUG}/actions/permissions" --jq .enabled
probe_row secret-push-prot         "secret push protection enabled"    value      "enabled"  repo gh api "repos/${REPO_SLUG}" --jq .security_and_analysis.secret_scanning_push_protection.status
probe_row codeql                   "code scanning enabled"             value      "enabled"  repo gh api "repos/${REPO_SLUG}" --jq .security_and_analysis.code_scanning.status
probe_row discussions              "discussions enabled"                value      "true"     repo gh api "repos/${REPO_SLUG}" --jq .has_discussions
probe_row code-owner-review        "required code-owner review"        capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection/required_pull_request_reviews" --jq .require_code_owner_review
probe_row branch-push-restrictions "branch push restrictions"           capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection/restrictions"
probe_row ruleset-bypass-lists     "ruleset bypass lists"              capability ""         repo gh api "repos/${REPO_SLUG}/rulesets" --jq '[.[] | (.bypass_actors // []) | length] | add // 0'

# Organization-level capabilities. The organization does not exist until Lab 00
# creates it, so these rows report BLOCKED until then - which is a statement
# about the environment, not about the platform.
probe_row teams                    "teams"                             presence   ""         org  gh api "orgs/${ORG}/teams"
probe_row org-rulesets             "org-wide rulesets"                 enterprise ""         org  gh api "orgs/${ORG}/rulesets"
probe_row org-audit                "org audit log"                     enterprise ""         org  gh api "orgs/${ORG}/audit-log"

# Projects (v2) live under the organization owner. There is exactly one
# projects row: --owner "$OWNER" and --owner "$ORG" are the same query,
# because OWNER is derived from ORG. This row needs the `read:project`
# scope; without it `gh` refuses and the row is BLOCKED with that message.
probe_row projects                 "projects (needs read:project scope)" presence  ""        none gh project list --owner "$OWNER" --format json

# One JSON document: [{"key":…,"label":…,"value":…,"verdict":…}, …]
{
  printf '['
  first=1
  for row in ${ROWS[@]+"${ROWS[@]}"}; do
    if [ "$first" -eq 1 ]; then first=0; else printf ','; fi
    printf '%s' "$row"
  done
  printf ']\n'
} > "$PROBE_JSON"

printf '\nJSON written to %s\n' "$PROBE_JSON"
