#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

label="${LAB_PREFIX}01"

# 1. An issue with the lab label exists
issue_num="$(api "repos/${REPO_SLUG}/issues?state=all&labels=${label}" | jq -r '[.[] | select(has("pull_request") | not)] | .[0].number // empty')"
if [ -n "$issue_num" ]; then
  ok "an issue labelled ${label} exists (#${issue_num})"

  # 2. It was closed by a pull request
  #    closed_by is a single user object, not an array — indexing it as one
  #    ([.closed_by[]?.html_url]) always errors, so the assertion could never
  #    pass. Read the field, then wrap it for join().
  closer="$(api "repos/${REPO_SLUG}/issues/${issue_num}" --jq '[.closed_by.html_url // empty] | join(",")')"
  if [ -n "$closer" ]; then
    ok "the issue was closed by a pull request"
  else
    bad "the issue was closed by a pull request" "a linked PR" "(not closed by a PR)"
  fi

  # 3. It has an assignee
  assignee="$(api "repos/${REPO_SLUG}/issues/${issue_num}" --jq '.assignees | length')"
  check "the issue has an assignee" "1" "$assignee"
else
  bad "an issue labelled ${label} exists" "one issue" "(none found)"
fi

# 4. A merged PR titled for this lab exists
merged="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r --arg re '^\\[Lab 01\\]' '.[] | select(.merged_at != null) | select(.title | test($re)) | .number' | head -1)"
if [ -n "$merged" ]; then
  ok "a merged PR titled '[Lab 01] ...' exists (#${merged})"
else
  bad "a merged PR titled '[Lab 01] ...' exists" "one merged PR" "(none found)"
fi

# 5. The export function is on main
if gh api "repos/${REPO_SLUG}/contents/src/application/exportReport.ts?ref=main" --jq '.content' 2>/dev/null \
  | base64 -d 2>/dev/null | grep -q "exportOrderCsv"; then
  ok "src/application/exportReport.ts exports exportOrderCsv"
else
  bad "src/application/exportReport.ts exports exportOrderCsv" "exportOrderCsv" "(not found on main)"
fi

# 6. The API doc is on main, with a provenance footer
apidoc="$(api "repos/${REPO_SLUG}/contents/docs/api/orders-export.md?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$apidoc" ]; then
  ok "docs/api/orders-export.md exists on main"
  if grep -qE '^<!-- produced-by: Lab 01 — issue-to-pr -->$' <<< "$apidoc"; then
    ok "the API doc has a provenance footer"
  else
    bad "the API doc has a provenance footer" "<!-- produced-by: Lab 01 — issue-to-pr -->" "(missing)"
  fi
else
  bad "docs/api/orders-export.md exists on main" "docs/api/orders-export.md" "(not found on main)"
fi

finish "Lab 01"
