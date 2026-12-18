#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. CODEOWNERS exists on main and names a real team
co="$(api "repos/${REPO_SLUG}/contents/.github/CODEOWNERS?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$co" ]; then
  ok ".github/CODEOWNERS exists on main"
  check_contains "CODEOWNERS references ${TEAM_CORE}" "$TEAM_CORE" "$co"
  check_contains "CODEOWNERS references ${TEAM_PLATFORM}" "$TEAM_PLATFORM" "$co"
else
  bad ".github/CODEOWNERS exists on main" "the file" "(not found)"
fi

# 2. A PR touching src/domain/ requested a team-core reviewer
# `tr -d '\r'` because Windows jq emits CRLF, and a trailing \r breaks API URLs.
found=0
for pr in $(api "repos/${REPO_SLUG}/pulls?state=all&per_page=50" | jq -r '.[].number' | tr -d '\r'); do
  files="$(api "repos/${REPO_SLUG}/pulls/${pr}/files" | jq -r '.[].filename' | tr -d '\r')"
  case "$files" in
    *src/domain/*)
      teams="$(api "repos/${REPO_SLUG}/pulls/${pr}/requested_reviewers" --jq '.teams[]?.slug' 2>/dev/null)"
      if printf '%s' "$teams" | grep -q "$TEAM_CORE"; then
        ok "PR #${pr} touching src/domain/ requested ${TEAM_CORE}"
        found=1
        break
      fi
      ;;
  esac
done
if [ "$found" -eq 0 ]; then
  bad "a PR touching src/domain/ requested ${TEAM_CORE}" "one such PR" "(none found)"
fi

# 3. The codeowner-approval job exists
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
check_contains "CI contains a codeowner-approval job" "codeowner-approval" "$ci_content"

# 4. The runbook exists
own="docs/runbooks/code-ownership.md"
if [ -f "$own" ]; then
  ok "docs/runbooks/code-ownership.md exists"
  if grep -qE '^<!-- produced-by: Lab 07 — ownership-codeowners -->$' "$own"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 07 — ownership-codeowners -->" "(missing)"
  fi
else
  bad "docs/runbooks/code-ownership.md exists" "the file" "(missing)"
fi

finish "Lab 07"
