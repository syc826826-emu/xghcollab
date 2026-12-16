#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. A cross-repository pull request exists
cross=""
for pr in $(api "repos/${REPO_WEB_APP}/pulls?state=all&per_page=50" | jq -r '.[].number'); do
  head_repo="$(api "repos/${REPO_WEB_APP}/pulls/${pr}" --jq '.head.repo.full_name // ""')"
  if [ "$head_repo" = "$REPO_API" ] || [ "$head_repo" = "$REPO_SHARED" ]; then
    cross="$pr"
    break
  fi
done

if [ -n "$cross" ]; then
  ok "a cross-repository pull request exists in ${REPO_WEB_APP} (#${cross})"
else
  bad "a cross-repository pull request exists in ${REPO_WEB_APP}" "one PR" "(none found)"
fi

# 2. The shared code was published
# Needs the read:packages scope. Without it the API answers 403 and this
# silently reports 0 - so the scope is refreshed in Lab 10's README.
packages="$(api "orgs/${ORG}/packages?package_type=npm" | jq 'length' 2>/dev/null || echo 0)"
if [ "${packages:-0}" -ge 1 ]; then
  ok "a package was published to GitHub Packages"
else
  bad "a package was published to GitHub Packages" ">= 1" "${packages:-0}"
fi

# 3. The consumer depends on it
consumer_pkg="$(api "repos/${REPO_WEB_APP}/contents/package.json" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if printf '%s' "$consumer_pkg" | grep -qE "\"(@${ORG_LOGIN}/|github:)"; then
  ok "the consumer depends on the shared package"
else
  bad "the consumer depends on the shared package" "a shared dependency in package.json" "(not found)"
fi

# 4. The shared module reference exists
ref="docs/api/shared-tax-table.md"
if [ -f "$ref" ]; then
  ok "docs/api/shared-tax-table.md exists"
  if grep -qE '^<!-- produced-by: Lab 10 — innersource-reuse -->$' "$ref"; then
    ok "the reference has a provenance footer"
  else
    bad "the reference has a provenance footer" "<!-- produced-by: Lab 10 — innersource-reuse -->" "(missing)"
  fi
else
  bad "docs/api/shared-tax-table.md exists" "$ref" "(missing)"
fi

finish "Lab 10"
