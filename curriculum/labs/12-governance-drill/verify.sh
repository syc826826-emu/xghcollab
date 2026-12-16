#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. The audit script runs
if bash curriculum/scripts/audit-trail.sh >/dev/null 2>&1; then
  ok "curriculum/scripts/audit-trail.sh runs"
else
  bad "curriculum/scripts/audit-trail.sh runs" "exit 0" "non-zero exit"
fi

# 2. Its output mentions the governance artifacts
audit_out="$(bash curriculum/scripts/audit-trail.sh 2>/dev/null || true)"
check_contains "the audit trail lists rulesets in force" "Rulesets in force" "$audit_out"
check_contains "the audit trail lists deployments" "Deployments" "$audit_out"
# "Rulesets in force" and "Deployments" are the seeded script's own section
# headings - they print whenever the script runs at all, so they prove nothing.
# What the success criteria actually demand is the Lab 01 pull request and a
# merge that bypassed a rule.
check_contains "the audit trail contains a bypass" "bypass" "$audit_out"

# 3. The ADR and the runbooks exist
for p in docs/adr/ADR-0002-release-governance.md docs/runbooks/offboarding.md docs/runbooks/governance-summary.md; do
  if [ -f "$p" ]; then
    ok "${p} exists"
    if grep -qE '^<!-- produced-by: Lab 12 — governance-drill -->$' "$p"; then
      ok "${p} has a provenance footer"
    else
      bad "${p} has a provenance footer" "<!-- produced-by: Lab 12 — governance-drill -->" "(missing)"
    fi
  else
    bad "${p} exists" "$p" "(missing)"
  fi
done

# 4. Every doc has a provenance footer
if bash curriculum/scripts/check-docs.sh >/dev/null 2>&1; then
  ok "every file under docs/ has a valid provenance footer"
else
  bad "every file under docs/ has a valid provenance footer" "0 problems" "$(bash curriculum/scripts/check-docs.sh 2>&1 | tail -1)"
fi

# 5. The teammate is back in the organization (removed then re-invited)
# GET /orgs/{org}/members/{username} answers 204 with NO body for a confirmed
# member, and gh api prints nothing and exits 0 on a 204 - so reading .state
# from it silently yields nothing. Use the member list instead.
member_login="$(api "orgs/${ORG}/members?per_page=100" --jq ".[] | select(.login==\"${TEACHME}\") | .login" 2>/dev/null | head -1)"
check "teammate ${TEACHME} is an active org member again" "${TEACHME}" "${member_login:-}"

finish "Lab 12"
