#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. A merged PR came from a hotfix branch
# `tr -d '\r'` because Windows jq emits CRLF, and a trailing \r breaks API URLs.
hotfix_pr=""
for pr in $(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" | jq -r '.[] | select(.merged_at != null) | .number' | tr -d '\r'); do
  head="$(api "repos/${REPO_SLUG}/pulls/${pr}" --jq '.head.ref')"
  case "$head" in
    hotfix/*) hotfix_pr="$pr"; break ;;
  esac
done

if [ -n "$hotfix_pr" ]; then
  ok "a merged PR came from a hotfix branch (#${hotfix_pr})"
else
  bad "a merged PR came from a hotfix branch" "one merged PR" "(none found)"
fi

# 2. A release exists that was tagged from a non-main branch
release_target="$(api "repos/${REPO_SLUG}/releases" | jq -r '.[] | select(.target_commitish | startswith("hotfix/")) | .tag_name' | tr -d '\r' | head -1)"
if [ -n "$release_target" ]; then
  ok "a release was tagged from a hotfix branch (${release_target})"
else
  bad "a release was tagged from a hotfix branch" "one release" "(none found)"
fi

# 3. Both runbooks exist with correct footers
for f in hotfix rollback; do
  p="docs/runbooks/${f}.md"
  if [ -f "$p" ]; then
    ok "docs/runbooks/${f}.md exists"
    if grep -qE '^<!-- produced-by: Lab 09 — hotfix-path -->$' "$p"; then
      ok "the ${f} runbook has a provenance footer"
    else
      bad "the ${f} runbook has a provenance footer" "<!-- produced-by: Lab 09 — hotfix-path -->" "(missing)"
    fi
  else
    bad "docs/runbooks/${f}.md exists" "$p" "(missing)"
  fi
done

finish "Lab 09"
