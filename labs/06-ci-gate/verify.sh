#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. The workflow on main contains the full pipeline
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"

if [ -n "$ci_content" ]; then
  ok ".github/workflows/ci.yml exists on main"
  for needle in "matrix:" "coverage" "audit"; do
    check_contains "ci.yml contains '${needle}'" "$needle" "$ci_content"
  done
  if printf '%s' "$ci_content" | grep -qE "gitleaks|trufflehog"; then
    ok "ci.yml contains a secret-scan step"
  else
    bad "ci.yml contains a secret-scan step" "gitleaks or trufflehog" "(neither found)"
  fi
  check_contains "ci.yml runs commitlint" "commitlint" "$ci_content"
else
  bad ".github/workflows/ci.yml exists on main" "the file" "(not found)"
fi

# 2. The ruleset requires the CI contexts
rs_body="$(api "repos/${REPO_SLUG}/rulesets" | jq -r '[.[] | select(.target == "branch") | select((.conditions.ref_name.include // []) | any(. == "refs/heads/main" or . == "~DEFAULT_BRANCH"))] | .[0].id // empty')"
if [ -n "$rs_body" ]; then
  contexts="$(api "repos/${REPO_SLUG}/rulesets/${rs_body}" \
    | jq -r '[.rules[]? | select(.type == "required_status_checks") | .parameters.required_status_checks[]?.context] | join(",")')"
  if [ -n "$contexts" ]; then
    ok "the ruleset requires status checks (${contexts})"
  else
    bad "the ruleset requires status checks" ">= 1 context" "(none)"
  fi
else
  bad "a branch ruleset exists" "one ruleset" "(none found)"
fi

# 3. The latest CI run on main succeeded
latest="$(api "repos/${REPO_SLUG}/actions/workflows/ci.yml/runs?branch=main&per_page=1" \
  | jq -r '.workflow_runs[0].conclusion // "none"')"
check "the latest CI run on main concluded successfully" "success" "$latest"

# 4. The flake runbook exists
flake="docs/runbooks/flaky-test-triage.md"
if [ -f "$flake" ]; then
  ok "docs/runbooks/flaky-test-triage.md exists"
  if grep -qE '^<!-- produced-by: Lab 06 — ci-gate -->$' "$flake"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 06 — ci-gate -->" "(missing)"
  fi
else
  bad "docs/runbooks/flaky-test-triage.md exists" "the file" "(missing)"
fi

finish "Lab 06"
