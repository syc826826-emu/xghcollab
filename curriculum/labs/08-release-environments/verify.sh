#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Both environments exist
envs="$(api "repos/${REPO_SLUG}/environments" --jq '.environments[].name' | tr '\n' ',')"
for e in staging production; do
  case "$envs" in
    *"$e"*) ok "environment '${e}' exists" ;;
    *)      bad "environment '${e}' exists" "${e}" "${envs:-none}" ;;
  esac
done

# 2. Production has required reviewers and a branch policy
prod="$(api "repos/${REPO_SLUG}/environments/production")"
reviewers="$(printf '%s' "$prod" | jq -r '[.protection_rules[]? | select(.type == "required_reviewers") | .reviewers[]?] | length')"
if [ "${reviewers:-0}" -ge 1 ]; then
  ok "production requires ${reviewers} reviewer(s)"
else
  bad "production requires at least one reviewer" ">= 1" "${reviewers:-0}"
fi

policy="$(api "repos/${REPO_SLUG}/environments/production/deployment-branch-policies" | jq -r '.branch_policies[]?.name' | tr '\n' ',')"
check_contains "production restricts deployments to main" "main" "$policy"

# 3. A production deployment succeeded
prod_ok="$(api "repos/${REPO_SLUG}/deployments?environment=production&per_page=50" | jq 'length')"
if [ "${prod_ok:-0}" -ge 1 ]; then
  ok "a production deployment exists"
else
  bad "a production deployment exists" ">= 1" "${prod_ok:-0}"
fi

# 4. A GitHub Release exists
releases="$(api "repos/${REPO_SLUG}/releases" | jq 'length')"
if [ "${releases:-0}" -ge 1 ]; then
  ok "a GitHub Release exists"
else
  bad "a GitHub Release exists" ">= 1" "${releases:-0}"
fi

# 5. The release runbook exists
rel="docs/runbooks/release.md"
if [ -f "$rel" ]; then
  ok "docs/runbooks/release.md exists"
  if grep -qE '^<!-- produced-by: Lab 08 — release-environments -->$' "$rel"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 08 — release-environments -->" "(missing)"
  fi
else
  bad "docs/runbooks/release.md exists" "the file" "(missing)"
fi

finish "Lab 08"
