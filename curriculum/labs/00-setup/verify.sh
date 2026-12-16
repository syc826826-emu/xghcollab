#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# org_member <org-login> <user-login>
# Prints the user's login when they are a member of the org, and nothing when
# they are not. GET /orgs/{org}/members/{username} cannot be used here: it
# answers 204 No Content with an empty body for a confirmed member, so it never
# returns a membership object to read. The member list can, and it needs only
# the read:org scope the kit already has.
org_member() {
  api "orgs/$1/members?per_page=100" \
    --jq ".[] | select(.login==\"$2\") | .login" 2>/dev/null | head -1
}

# 1. The organization exists and this repo lives in it
check "organization ${ORG} exists" "$ORG" "$(api "orgs/${ORG}" --jq '.login')"

repo_owner="$(api "repos/${REPO_SLUG}" --jq '.owner.login')"
check "lab repo is owned by ${ORG}" "$ORG" "$repo_owner"

# 2. Three teams exist
for team in "$TEAM_CORE" "$TEAM_PLATFORM" "$TEAM_WEB"; do
  found="$(api "orgs/${ORG}/teams" --jq ".[] | select(.slug == \"${team}\") | .slug" 2>/dev/null | head -1)"
  check "team ${team} exists" "$team" "${found:-none}"
done

# 3. The teammate is an org member and in team-core
member="$(org_member "$ORG" "$TEACHME")"
check "teammate ${TEACHME} is a member of ${ORG}" "${TEACHME}" "$member"

team_member="$(api "orgs/${ORG}/teams/${TEAM_CORE}/memberships/${TEACHME}" --jq '.state' 2>/dev/null || echo none)"
check "teammate is in ${TEAM_CORE}" "active" "$team_member"

# 4. The sibling repositories exist
for r in "$REPO_API" "$REPO_SHARED" "$REPO_WEB_APP"; do
  found="$(api "repos/${r}" --jq '.full_name' 2>/dev/null || echo none)"
  check "repository ${r} exists" "$r" "${found:-none}"
done

# 5. Both gh accounts are configured
accounts="$(gh auth status 2>/dev/null | grep -c "Logged in to github.com" || true)"
if [ "${accounts:-0}" -ge 2 ]; then
  ok "two gh accounts are configured"
else
  bad "two gh accounts are configured" "2 or more" "${accounts:-0}"
fi

# 6. The issue-template config is personalised — no {{ORG_LOGIN}} placeholder left
template_body="$(api "repos/${REPO_SLUG}/contents/.github/ISSUE_TEMPLATE/config.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$template_body" ]; then
  ok "the issue-template config is on main"
  if grep -qF '{{ORG_LOGIN}}' <<< "$template_body"; then
    bad "the issue-template config names your organization" "no {{ORG_LOGIN}} placeholder left" "{{ORG_LOGIN}} still present"
  else
    ok "the issue-template config names your organization"
  fi
else
  bad "the issue-template config is on main" ".github/ISSUE_TEMPLATE/config.yml" "(not found on main)"
fi

# 7. The onboarding artifact is on main and carries a provenance footer
onboarding="docs/onboarding/01-first-week.md"
onboarding_body="$(api "repos/${REPO_SLUG}/contents/${onboarding}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$onboarding_body" ]; then
  ok "onboarding guide exists on main"
  if grep -qE '^<!-- produced-by: Lab 00 — setup -->$' <<< "$onboarding_body"; then
    ok "onboarding guide has a provenance footer"
  else
    bad "onboarding guide has a provenance footer" "<!-- produced-by: Lab 00 — setup -->" "(missing)"
  fi
  teams="$(grep -ci "team" <<< "$onboarding_body" || true)"
  if [ "${teams:-0}" -ge 3 ]; then
    ok "onboarding guide names the teams"
  else
    bad "onboarding guide names the teams" ">= 3 mentions" "${teams:-0}"
  fi
else
  bad "onboarding guide exists on main" "${onboarding}" "(not found on main)"
fi

finish "Lab 00"
