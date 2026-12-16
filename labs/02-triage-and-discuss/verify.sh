#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Discussions are enabled
has_discussions="$(api "repos/${REPO_SLUG}" --jq '.has_discussions')"
check "discussions are enabled" "true" "$has_discussions"

# 2. An RFC discussion exists, with at least one reply
rfc_replies="$(api graphql -f query='
  query($owner:String!,$repo:String!){
    repository(owner:$owner,name:$repo){ discussions(first:50){ nodes{ title category{ name } comments { totalCount } } } }
  }' -F owner="$ORG" -F repo="$REPO" --jq '[.data.repository.discussions.nodes[] | select(.category.name == "RFC")] | map(.comments.totalCount) | (max // 0)' 2>/dev/null || echo 0)"
if [ "${rfc_replies:-0}" -ge 1 ]; then
  ok "an RFC discussion exists with at least one reply"
else
  bad "an RFC discussion exists with at least one reply" ">= 1 reply on an RFC discussion" "${rfc_replies:-0}"
fi

# 3. The taxonomy labels exist
for lbl in bug P1 needs-repro duplicate; do
  found="$(api "repos/${REPO_SLUG}/labels" --jq ".[] | select(.name == \"${lbl}\") | .name" 2>/dev/null | head -1)"
  check "label ${lbl} exists" "$lbl" "${found:-none}"
done

# 4. The five seeded issues carry taxonomy labels
#    Count only issues carrying the "support:" label Step 0 applied, so the
#    count means "the five seeded issues were triaged" rather than "this
#    repository has five labelled issues". Pull requests are excluded too: the
#    REST "issues" endpoint returns PRs as well.
labelled="$(api "repos/${REPO_SLUG}/issues?state=all&per_page=100" \
  | jq '[.[] | select(has("pull_request") | not) | select(((.labels | map(.name) | map(select(. == "bug" or . == "P1" or . == "P2" or . == "P3" or . == "needs-repro" or . == "duplicate" or . == "good-first-issue"))) | length) > 0) | select((.labels | map(.name) | any(. == "support:")))] | length')"
if [ "${labelled:-0}" -ge 5 ]; then
  ok "the five seeded issues are triaged"
else
  bad "the five seeded issues are triaged" ">= 5" "${labelled:-0}"
fi

# 5. Milestone v1.4 exists with a due date and at least one attached issue
ms="$(api "repos/${REPO_SLUG}/milestones" --jq '.[] | select(.title == "v1.4") | [.due_on, (.open_issues + .closed_issues)] | @tsv' 2>/dev/null | head -1)"
due="$(printf '%s' "$ms" | cut -f1)"
attached="$(printf '%s' "$ms" | cut -f2)"
if [ -n "$ms" ]; then
  ok "milestone v1.4 exists"
  if [ "$due" != "null" ] && [ -n "$due" ]; then
    ok "milestone v1.4 has a due date"
  else
    bad "milestone v1.4 has a due date" "a date" "(none)"
  fi
  if [ "${attached:-0}" -ge 1 ]; then
    ok "milestone v1.4 has issues attached"
  else
    bad "milestone v1.4 has issues attached" ">= 1" "${attached:-0}"
  fi
else
  bad "milestone v1.4 exists" "v1.4" "(none found)"
fi

# 6. The ADR is on main, with the right footer and sections
adr="docs/adr/ADR-0001-export-status-transport.md"
adr_body="$(api "repos/${REPO_SLUG}/contents/${adr}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$adr_body" ]; then
  ok "the ADR exists on main"
  if grep -qE '^<!-- produced-by: Lab 02 — triage-and-discuss -->$' <<< "$adr_body"; then
    ok "the ADR has a provenance footer"
  else
    bad "the ADR has a provenance footer" "<!-- produced-by: Lab 02 — triage-and-discuss -->" "(missing)"
  fi
  for section in Context Decision Consequences "Alternatives considered"; do
    if grep -qi "^## ${section}" <<< "$adr_body"; then
      ok "the ADR has a '${section}' section"
    else
      bad "the ADR has a '${section}' section" "## ${section}" "(missing)"
    fi
  done
else
  bad "the ADR exists on main" "$adr" "(not found on main)"
fi

finish "Lab 02"
