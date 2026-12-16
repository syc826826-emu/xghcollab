#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Reconstructs the audit trail from the public API.
# Usage: audit-trail.sh [--format text|json] [--since 90d]
#
# Sections: merged pull requests, reviews per pull request, commits that reached
# the default branch, deployments, workflow runs, rulesets in force, and rule
# bypass candidates.
#
# A bypass is inferred from a merge that carries no approving review: there is
# no bypass-events endpoint on the Free plan, so the absence of an approving
# review is the signal an --admin merge leaves behind. Lab 12 extends this
# script with path filtering and per-rule attribution; the --since window and
# the bypass heuristic seeded here are its starting point.
#
# Every section is read from the API. If a section cannot be read — no token,
# a missing scope, an unreachable repository — the failure is counted and the
# script exits non-zero, so a broken environment can never look like an empty
# audit trail.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./env.sh
source "${SCRIPT_DIR}/env.sh" || exit 1

FORMAT="text"
SINCE="90d"
while [ $# -gt 0 ]; do
  case "$1" in
    --format)
      [ $# -ge 2 ] || { echo "--format needs a value (text or json)" >&2; exit 2; }
      FORMAT="$2"; shift 2 ;;
    --since)
      [ $# -ge 2 ] || { echo "--since needs a value (for example 90d)" >&2; exit 2; }
      SINCE="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$FORMAT" in
  text|json) ;;
  *) echo "unknown --format: $FORMAT (use text or json)" >&2; exit 2 ;;
esac

# --since takes a window (90d, 12w, 6m) and becomes an ISO-8601 cutoff. The
# cutoff is passed to the API as `since=` on the endpoints that support it, and
# applied locally to the pull-request list, whose endpoint does not filter on
# `since` itself.
SINCE_DAYS=""
case "$SINCE" in
  *d) SINCE_DAYS="${SINCE%d}" ;;
  *w) SINCE_DAYS=$(( ${SINCE%w} * 7 )) ;;
  *m) SINCE_DAYS=$(( ${SINCE%m} * 30 )) ;;
esac
case "$SINCE_DAYS" in
  ''|*[!0-9]*)
    echo "unknown --since window: $SINCE (use 90d, 12w or 6m)" >&2
    exit 2 ;;
esac
SINCE_ISO="$(jq -nr --argjson days "$SINCE_DAYS" '(now - ($days * 86400)) | floor | todate')"

FAILED_SECTIONS=0
FAILED_NAMES=""

# api_pages <endpoint> — every page of a REST endpoint, wrapped in an outer
# JSON array. gh api --paginate --slurp is what makes one jq pass see all of
# the pages instead of only the first hundred.
api_pages() {
  gh api --paginate --slurp "$1" 2>/dev/null
}

# fetch <name> <endpoint> <variable> <jq-filter> [jq arguments...]
# Reads one section of the audit trail into <variable>. A read that fails is
# counted and leaves the variable empty, so the failure is visible in the
# output and in the exit status.
fetch() {
  local name="$1" endpoint="$2" variable="$3" filter="$4"
  shift 4
  local pages="" value=""
  if ! pages="$(api_pages "$endpoint")"; then
    printf 'audit-trail.sh: could not read %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  if ! value="$(printf '%s' "$pages" | jq "$@" "$filter")"; then
    printf 'audit-trail.sh: could not parse %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  printf -v "$variable" '%s' "$value"
  return 0
}

# The default branch is read once, from the API, and reused below.
if ! DEFAULT_BRANCH="$(gh api "repos/${REPO_SLUG}" --jq .default_branch 2>/dev/null)" || [ -z "$DEFAULT_BRANCH" ]; then
  printf 'audit-trail.sh: could not read the default branch of %s\n' "$REPO_SLUG" >&2
  exit 1
fi

# 1. Merged pull requests, within the window.
merged_prs='[]'
fetch "merged pull requests" \
  "repos/${REPO_SLUG}/pulls?state=closed&per_page=100&since=${SINCE_ISO}" merged_prs \
  '[.[][] | select(.merged_at != null) | select(.merged_at >= $since) | {number, title, author: .user.login, merged_at, merged_by: (.merged_by.login // "-")}]' \
  --arg since "$SINCE_ISO"

# 2. The reviews of every merged pull request.
reviews='[]'
for pr in $(printf '%s' "$merged_prs" | jq -r '.[].number'); do
  pr_reviews='[]'
  if ! pr_reviews="$(api_pages "repos/${REPO_SLUG}/pulls/${pr}/reviews?per_page=100" \
    | jq '[.[][] | {state, reviewer: .user.login, submitted_at}]')"; then
    printf 'audit-trail.sh: could not read reviews for pull request #%s\n' "$pr" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} reviews(#${pr})"
    continue
  fi
  reviews="$(printf '%s' "$reviews" | jq --argjson pr "$pr" --argjson revs "$pr_reviews" \
    '. + [$revs[] | . + {pull_request: $pr}]')"
done

# 3. Commits that reached the default branch.
commits='[]'
fetch "commits" \
  "repos/${REPO_SLUG}/commits?sha=${DEFAULT_BRANCH}&per_page=100&since=${SINCE_ISO}" commits \
  '[.[][] | {sha: .sha, date: .commit.author.date, message: (.commit.message | split("\n")[0])}]'

# 4. Deployments.
deployments='[]'
fetch "deployments" \
  "repos/${REPO_SLUG}/deployments?per_page=100&since=${SINCE_ISO}" deployments \
  '[.[][] | {environment, created_at, creator: (.creator.login // "-"), ref, task}]'

# 5. Workflow runs.
workflow_runs='[]'
fetch "workflow runs" \
  "repos/${REPO_SLUG}/actions/runs?per_page=100" workflow_runs \
  '[.[] | .workflow_runs[] | {name, status, conclusion, head_branch, created_at}]'

# 6. Rulesets in force.
rulesets='[]'
fetch "rulesets" \
  "repos/${REPO_SLUG}/rulesets?per_page=100" rulesets \
  '[.[][] | {id, name, target, enforcement, refs: ([.conditions.ref_name.include[]?] | join(","))}]'

# 7. Rule bypass candidates: merges that carry no approving review.
bypasses="$(printf '%s' "$merged_prs" | jq --argjson reviews "$reviews" \
  '[.[] | . as $pr | {number: $pr.number, title: $pr.title, merged_at: $pr.merged_at, merged_by: $pr.merged_by, approving_reviews: ([$reviews[] | select(.pull_request == $pr.number and .state == "APPROVED")] | length)} | select(.approving_reviews == 0)]')"

if [ "$FORMAT" = "text" ]; then
  echo "=== Merged pull requests ==="
  printf '%-6s %-52s %-16s %-22s %s\n' "PR" "TITLE" "AUTHOR" "MERGED AT" "MERGED BY"
  if [ "$(printf '%s' "$merged_prs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$merged_prs" | jq -r '.[] | [.number, .title, .author, .merged_at, .merged_by] | @tsv' \
      | while IFS=$'\t' read -r num title author merged merged_by; do
          printf '%-6s %-52s %-16s %-22s %s\n' "$num" "${title:0:52}" "$author" "$merged" "$merged_by"
        done
  fi

  echo
  echo "=== Reviews per pull request ==="
  if [ "$(printf '%s' "$reviews" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$reviews" | jq -r 'group_by(.pull_request)[] | "PR #\(.[0].pull_request): " + (map("\(.state) by \(.reviewer) at \(.submitted_at)") | join("; "))'
  fi

  echo
  echo "=== Commits that reached ${DEFAULT_BRANCH} ==="
  if [ "$(printf '%s' "$commits" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$commits" | jq -r '.[] | [.sha, .date, .message] | @tsv' \
      | while IFS=$'\t' read -r sha date msg; do
          printf '%-9s %-22s %s\n' "${sha:0:8}" "$date" "$msg"
        done
  fi

  echo
  echo "=== Deployments ==="
  if [ "$(printf '%s' "$deployments" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$deployments" | jq -r '.[] | [.environment, .created_at, .creator] | @tsv' \
      | while IFS=$'\t' read -r env created creator; do
          printf '%-14s %-22s %s\n' "$env" "$created" "$creator"
        done
  fi

  echo
  echo "=== Workflow runs ==="
  if [ "$(printf '%s' "$workflow_runs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$workflow_runs" | jq -r '.[] | [.name, (.conclusion // .status), .head_branch, .created_at] | @tsv' \
      | while IFS=$'\t' read -r name concl branch created; do
          printf '%-16s %-12s %-22s %s\n' "$name" "$concl" "$branch" "$created"
        done
  fi

  echo
  echo "=== Rulesets in force ==="
  if [ "$(printf '%s' "$rulesets" | jq 'length')" -eq 0 ]; then
    echo "(none)"
  else
    printf '%s' "$rulesets" | jq -r '.[] | [.name, .target, .enforcement, .refs] | @tsv' \
      | while IFS=$'\t' read -r name target enforce refs; do
          printf '%-24s %-8s %-10s %s\n' "$name" "$target" "$enforce" "$refs"
        done
  fi

  echo
  echo "=== Rule bypass candidates ==="
  echo "(a merge with no approving review — the signal an --admin merge leaves behind)"
  if [ "$(printf '%s' "$bypasses" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$bypasses" | jq -r '.[] | [.number, .title, .merged_at, .merged_by, (.approving_reviews | tostring)] | @tsv' \
      | while IFS=$'\t' read -r num title merged merged_by approvals; do
          printf '%-6s %-52s %-22s %-16s %s approving review(s)\n' "$num" "${title:0:52}" "$merged" "$merged_by" "$approvals"
        done
  fi
fi

if [ "$FORMAT" = "json" ]; then
  # One JSON document, one key per section. The sections are streamed in and
  # merged, so no section has to fit in a command-line argument.
  {
    jq -n --arg since "$SINCE_ISO" --arg default_branch "$DEFAULT_BRANCH" \
      '{since: $since, default_branch: $default_branch}'
    printf '%s' "$merged_prs"    | jq -c '{merged_pull_requests: .}'
    printf '%s' "$reviews"       | jq -c '{reviews: .}'
    printf '%s' "$commits"       | jq -c '{commits: .}'
    printf '%s' "$deployments"   | jq -c '{deployments: .}'
    printf '%s' "$workflow_runs" | jq -c '{workflow_runs: .}'
    printf '%s' "$rulesets"      | jq -c '{rulesets: .}'
    printf '%s' "$bypasses"      | jq -c '{bypass_candidates: .}'
    jq -n --argjson count "$FAILED_SECTIONS" --arg names "$FAILED_NAMES" \
      '{failed_sections: $count, failed_section_names: $names}'
  } | jq -s 'add'
fi

if [ "$FAILED_SECTIONS" -gt 0 ]; then
  printf 'audit-trail.sh: %d section(s) could not be read:%s\n' "$FAILED_SECTIONS" "$FAILED_NAMES" >&2
  exit 1
fi
