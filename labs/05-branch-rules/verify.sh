#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# The list endpoint returns ruleset summaries without conditions or rules, so
# fetch each ruleset by id and build a list of full objects first. `tr -d '\r'`
# because Windows jq emits CRLF, and a trailing \r breaks API URLs and integer
# comparisons.
ruleset_ids="$(api "repos/${REPO_SLUG}/rulesets" | jq -r '.[].id' | tr -d '\r')"
rulesets="[]"
for rs_id in $ruleset_ids; do
  rs_detail="$(api "repos/${REPO_SLUG}/rulesets/${rs_id}")"
  [ -n "$rs_detail" ] || continue
  rulesets="$(printf '%s' "$rulesets" | jq --argjson d "$rs_detail" '. + [$d]')"
done

main_targets="$(printf '%s' "$rulesets" | jq -r '[.[] | select(.target == "branch") | select((.conditions.ref_name.include // []) | any(. == "refs/heads/main" or . == "~DEFAULT_BRANCH"))] | length' 2>/dev/null | tr -d '\r')"
hotfix_targets="$(printf '%s' "$rulesets" | jq -r '[.[] | select(.target == "branch") | select((.conditions.ref_name.include // []) | any(. == "hotfix/**" or (. | startswith("refs/heads/hotfix"))))] | length' 2>/dev/null | tr -d '\r')"
if [ "${main_targets:-0}" -ge 1 ] && [ "${hotfix_targets:-0}" -ge 1 ]; then
  ok "a ruleset targets the default branch and one targets hotfix/**"
else
  bad "rulesets target the default branch and hotfix/**" ">= 1 each" "main=${main_targets:-0} hotfix=${hotfix_targets:-0}"
fi

# A ruleset targeting the default branch (either literal or the ~DEFAULT_BRANCH alias)
main_rs="$(printf '%s' "$rulesets" | jq -r '
  [ .[]
    | select(.target == "branch")
    | select((.conditions.ref_name.include // []) | any(. == "refs/heads/main" or . == "~DEFAULT_BRANCH"))
  ] | .[0].id // empty' | tr -d '\r')"

if [ -n "$main_rs" ]; then
  ok "a ruleset targets the default branch (id ${main_rs})"

  rs_body="$(api "repos/${REPO_SLUG}/rulesets/${main_rs}")"

  for rule in pull_request required_status_checks commit_message_pattern non_fast_forward; do
    present="$(printf '%s' "$rs_body" | jq -r --arg r "$rule" '[.rules[]? | select(.type == $r)] | length' | tr -d '\r')"
    if [ "${present:-0}" -ge 1 ]; then
      ok "the default-branch ruleset has a '${rule}' rule"
    else
      bad "the default-branch ruleset has a '${rule}' rule" ">= 1" "${present:-0}"
    fi
  done

  bypass="$(printf '%s' "$rs_body" | jq '.bypass_actors | length' | tr -d '\r')"
  if [ "${bypass:-0}" -ge 1 ]; then
    ok "the default-branch ruleset has a bypass list"
  else
    bad "the default-branch ruleset has a bypass list" ">= 1 actor" "${bypass:-0}"
  fi
else
  bad "a ruleset targets the default branch" "one ruleset" "(none found)"
fi

# A ruleset targeting hotfix/**
hotfix_rs="$(printf '%s' "$rulesets" | jq -r '.[] | select(.conditions.ref_name.include // [] | any(startswith("refs/heads/hotfix"))) | .id' | tr -d '\r' | head -1)"
if [ -n "$hotfix_rs" ]; then
  ok "a ruleset targets hotfix/** (id ${hotfix_rs})"
else
  bad "a ruleset targets hotfix/**" "one ruleset" "(none found)"
fi

# Branch protection restricts pushes to team-platform
restrictions="$(api "repos/${REPO_SLUG}/branches/main/protection" --jq '.restrictions.teams // [] | map(.slug) | join(",")')"
check_contains "branch protection restricts pushes to ${TEAM_PLATFORM}" "$TEAM_PLATFORM" "$restrictions"

# The policy-as-code script exists
if [ -f "scripts/apply-rulesets.sh" ]; then
  ok "scripts/apply-rulesets.sh exists"
else
  bad "scripts/apply-rulesets.sh exists" "the file" "(missing)"
fi

# The runbook exists with a footer
policy="docs/runbooks/branch-policy.md"
if [ -f "$policy" ]; then
  ok "docs/runbooks/branch-policy.md exists"
  if grep -qE '^<!-- produced-by: Lab 05 — branch-rules -->$' "$policy"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 05 — branch-rules -->" "(missing)"
  fi
else
  bad "docs/runbooks/branch-policy.md exists" "the file" "(missing)"
fi

finish "Lab 05"
