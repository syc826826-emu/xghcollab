#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# Find a merged PR that has both a CHANGES_REQUESTED and an APPROVED review
# `tr -d '\r'` because Windows jq.exe emits CRLF, and a trailing \r in the PR
# number becomes an invalid control character in the API URL.
prs="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r '.[] | select(.merged_at != null) | .number' | tr -d '\r')"

found_both=""
found_teammate=""
for pr in $prs; do
  states="$(api "repos/${REPO_SLUG}/pulls/${pr}/reviews" | jq -r '.[].state' | tr -d '\r' | sort -u | tr '\n' ',')"
  # Test the two states independently. The states are sorted alphabetically, so
  # the string reads "APPROVED,CHANGES_REQUESTED" — an ordered glob
  # (*CHANGES_REQUESTED*APPROVED*) can never match it.
  has_cr=0
  has_ap=0
  case "$states" in *CHANGES_REQUESTED*) has_cr=1 ;; esac
  case "$states" in *APPROVED*) has_ap=1 ;; esac
  if [ "$has_cr" -eq 1 ] && [ "$has_ap" -eq 1 ]; then
    found_both="$pr"
  fi
  if api "repos/${REPO_SLUG}/pulls/${pr}/reviews" | jq -e --arg u "$TEACHME" '.[] | select(.user.login == $u and .state == "APPROVED")' >/dev/null 2>&1; then
    found_teammate="$pr"
  fi
done

if [ -n "$found_both" ]; then
  ok "a PR exists with both CHANGES_REQUESTED and APPROVED reviews (#${found_both})"
else
  bad "a PR exists with both CHANGES_REQUESTED and APPROVED reviews" "one such PR" "(none found)"
fi

if [ -n "$found_teammate" ]; then
  ok "the teammate ${TEACHME} approved a PR (#${found_teammate})"
else
  bad "the teammate ${TEACHME} approved a PR" "an approval from ${TEACHME}" "(none found)"
fi

# The runbook is on main
policy="docs/runbooks/review-policy.md"
policy_body="$(api "repos/${REPO_SLUG}/contents/${policy}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$policy_body" ]; then
  ok "docs/runbooks/review-policy.md exists on main"
  if grep -qE '^<!-- produced-by: Lab 04 — code-review -->$' <<< "$policy_body"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 04 — code-review -->" "(missing)"
  fi
else
  bad "docs/runbooks/review-policy.md exists on main" "$policy" "(not found on main)"
fi

finish "Lab 04"
