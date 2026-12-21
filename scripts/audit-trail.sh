#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Reconstructs the audit trail from the public API.
# Usage: audit-trail.sh [--format text|json] [--since 90d] [--path src/domain/]
#
# Sections: merged pull requests, reviews per pull request, pull requests that
# touched the path filter, commits that reached the default branch, deployments
# with the environment approval that unblocked them, environment approvals,
# workflow runs, rulesets in force, and rule bypass candidates.
#
# A bypass is inferred from a merge that carries no approving review: there is
# no bypass-events endpoint on the Free plan, so the absence of an approving
# review is the signal an --admin merge leaves behind. GitHub's pull request
# list endpoint returns merged_by as null, so the account that pressed merge is
# read from each pull request's detail endpoint.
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
PATH_FILTER="src/domain/"
while [ $# -gt 0 ]; do
  case "$1" in
    --format)
      [ $# -ge 2 ] || { echo "--format needs a value (text or json)" >&2; exit 2; }
      FORMAT="$2"; shift 2 ;;
    --since)
      [ $# -ge 2 ] || { echo "--since needs a value (for example 90d)" >&2; exit 2; }
      SINCE="$2"; shift 2 ;;
    --path)
      [ $# -ge 2 ] || { echo "--path needs a value (for example src/domain/)" >&2; exit 2; }
      PATH_FILTER="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$FORMAT" in
  text|json) ;;
  *) echo "unknown --format: $FORMAT (use text or json)" >&2; exit 2 ;;
esac

# --since takes a window (90d, 12w, 6m) and becomes an ISO-8601 cutoff. The
# cutoff is passed to the API as `since=` on the endpoints that support it, and
# applied locally to the pull-request, deployment and workflow-run lists,
# which do not filter on `since` themselves.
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
SINCE_ISO="$(jq -nr --argjson days "$SINCE_DAYS" '(now - ($days * 86400)) | floor | todate' | tr -d '\r')"

FAILED_SECTIONS=0
FAILED_NAMES=""

# gh_retry <gh arguments...> — run a gh command, retrying a transient failure
# (a dropped connection, a 5xx) a few times before giving up. The audit is
# only useful if a flaky network cannot turn into a missing section or a
# spurious failure.
gh_retry() {
  local attempt=1 out=""
  while [ "$attempt" -le 3 ]; do
    if out="$(gh "$@" 2>/dev/null)"; then
      printf '%s' "$out"
      return 0
    fi
    attempt=$((attempt + 1))
    sleep 1
  done
  return 1
}

# api_pages <endpoint> — every page of a REST endpoint, wrapped in an outer
# JSON array. gh api --paginate --slurp is what makes one jq pass see all of
# the pages instead of only the first hundred.
api_pages() {
  gh_retry api --paginate --slurp "$1"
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
if ! DEFAULT_BRANCH="$(gh_retry api "repos/${REPO_SLUG}" --jq .default_branch | tr -d '\r')" || [ -z "$DEFAULT_BRANCH" ]; then
  printf 'audit-trail.sh: could not read the default branch of %s\n' "$REPO_SLUG" >&2
  exit 1
fi

# 1. Merged pull requests, within the window.
merged_prs='[]'
fetch "merged pull requests" \
  "repos/${REPO_SLUG}/pulls?state=closed&per_page=100&since=${SINCE_ISO}" merged_prs \
  '[.[][] | select(.merged_at != null) | select(.merged_at >= $since) | {number, title, author: .user.login, merged_at, merged_by: (.merged_by.login // "-")}]' \
  --arg since "$SINCE_ISO"

# The list endpoint does not populate merged_by (it comes back null), so read
# each pull request's detail endpoint for the account that pressed merge. This
# is the "who did it" of the bypass question.
for pr in $(printf '%s' "$merged_prs" | jq -r '.[].number' | tr -d '\r'); do
  merged_by='-'
  if detail="$(gh_retry api "repos/${REPO_SLUG}/pulls/${pr}")"; then
    merged_by="$(printf '%s' "$detail" | jq -r '.merged_by.login // "-"' | tr -d '\r')"
  else
    printf 'audit-trail.sh: could not read pull request #%s\n' "$pr" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} pr(#${pr})"
  fi
  merged_prs="$(printf '%s' "$merged_prs" | jq --argjson pr "$pr" --arg mb "$merged_by" \
    'map(if .number == $pr then .merged_by = $mb else . end)')"
done

# 2. The reviews of every merged pull request.
reviews='[]'
for pr in $(printf '%s' "$merged_prs" | jq -r '.[].number' | tr -d '\r'); do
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

# 3. Pull requests whose changed files match the path filter, with the
#    approving reviewers of each. The files endpoint is paginated because a
#    large pull request can touch more than a hundred files.
path_prs='[]'
for pr in $(printf '%s' "$merged_prs" | jq -r '.[].number' | tr -d '\r'); do
  pr_files='[]'
  if ! pr_files="$(api_pages "repos/${REPO_SLUG}/pulls/${pr}/files?per_page=100" \
    | jq --arg path "$PATH_FILTER" '[.[][] | .filename | select(startswith($path))]')"; then
    printf 'audit-trail.sh: could not read files for pull request #%s\n' "$pr" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} files(#${pr})"
    continue
  fi
  if [ "$(printf '%s' "$pr_files" | jq 'length')" -gt 0 ]; then
    path_prs="$(printf '%s' "$path_prs" | jq --argjson pr "$pr" --argjson files "$pr_files" \
      --argjson prs "$merged_prs" --argjson reviews "$reviews" '
        ($prs[] | select(.number == $pr)) as $meta
        | . + [$meta + {
            files: $files,
            approvers: ([$reviews[] | select(.pull_request == $pr and .state == "APPROVED") | .reviewer] | unique)
          }]')"
  fi
done

# 4. Commits that reached the default branch.
commits='[]'
fetch "commits" \
  "repos/${REPO_SLUG}/commits?sha=${DEFAULT_BRANCH}&per_page=100&since=${SINCE_ISO}" commits \
  '[.[][] | {sha: .sha, date: .commit.author.date, message: (.commit.message | split("\n")[0])}]'

# 5. Deployments, within the window.
deployments='[]'
fetch "deployments" \
  "repos/${REPO_SLUG}/deployments?per_page=100" deployments \
  '[.[][] | select(.created_at >= $since) | {id, environment, created_at, creator: (.creator.login // "-"), ref, sha, task}]' \
  --arg since "$SINCE_ISO"

# 6. Workflow runs, within the window.
workflow_runs='[]'
fetch "workflow runs" \
  "repos/${REPO_SLUG}/actions/runs?per_page=100" workflow_runs \
  '[.[] | .workflow_runs[] | select(.created_at >= $since) | {id, name, path, event, status, conclusion, head_branch, head_sha, created_at}]' \
  --arg since "$SINCE_ISO"

# 7. Environment approvals: who unblocked a deployment that was waiting on a
#    protected environment. Only runs that deploy to an environment have any
#    approvals, so this walks the release workflow runs. A rejected approval
#    (state "rejected") is kept too: it explains a deployment that never ran.
release_runs="$(printf '%s' "$workflow_runs" | jq '[.[] | select(.path == ".github/workflows/release.yml") | {id, head_sha, event, created_at}]')"
environment_approvals='[]'
for run_id in $(printf '%s' "$release_runs" | jq -r '.[].id' | tr -d '\r'); do
  run_approvals='[]'
  if ! raw_approvals="$(gh_retry api "repos/${REPO_SLUG}/actions/runs/${run_id}/approvals")"; then
    printf 'audit-trail.sh: could not read approvals for workflow run %s\n' "$run_id" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} approvals(${run_id})"
    continue
  fi
  if ! run_approvals="$(printf '%s' "$raw_approvals" \
    | jq --argjson run "$run_id" --argjson runs "$release_runs" '
      ($runs[] | select(.id == $run)) as $r
      | [.[] | {
          run_id: $run,
          head_sha: $r.head_sha,
          event: $r.event,
          run_created_at: $r.created_at,
          environment: ([.environments[].name] | join(",")),
          state: .state,
          approver: .user.login,
          comment: (.comment // "")
        }]')"; then
    printf 'audit-trail.sh: could not parse approvals for workflow run %s\n' "$run_id" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} approvals(${run_id})"
    continue
  fi
  environment_approvals="$(printf '%s' "$environment_approvals" | jq --argjson a "$run_approvals" '. + $a')"
done

# Link each deployment to the approval that unblocked it: the approval from
# the release run with the same commit whose run started most recently before
# the deployment was created. A deployment that never needed approval (the
# unprotected staging environment) keeps null.
deployments="$(printf '%s' "$deployments" | jq --argjson approvals "$environment_approvals" '
  map(. as $d
    | ([ $approvals[]
         | select(.head_sha == $d.sha)
         | select((.environment | split(",")) | index($d.environment))
         | select(.run_created_at <= $d.created_at)
       ] | sort_by(.run_created_at) | last) as $a
    | . + {approval: (if $a then {run_id: $a.run_id, state: $a.state, approver: $a.approver} else null end)})')"

# 8. Rulesets in force. The list endpoint omits conditions, rules and bypass
#    actors, so each ruleset is read by id - the same detail the governance
#    question ("who can bypass it?") needs.
rulesets='[]'
fetch "rulesets" \
  "repos/${REPO_SLUG}/rulesets?per_page=100" rulesets \
  '[.[][] | {id, name, target, enforcement}]'
for rs in $(printf '%s' "$rulesets" | jq -r '.[].id' | tr -d '\r'); do
  if ! rs_detail="$(gh_retry api "repos/${REPO_SLUG}/rulesets/${rs}")"; then
    printf 'audit-trail.sh: could not read ruleset %s\n' "$rs" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ruleset(${rs})"
    continue
  fi
  refs="$(printf '%s' "$rs_detail" | jq -r '([.conditions.ref_name.include[]?] | join(","))' | tr -d '\r')"
  rule_types="$(printf '%s' "$rs_detail" | jq -r '[.rules[].type] | join(",")' | tr -d '\r')"
  bypass_actors="$(printf '%s' "$rs_detail" | jq -r '[.bypass_actors[]? | "\(.actor_type) \(.actor_id) via \(.bypass_mode)"] | if length == 0 then "(none)" else join(", ") end' | tr -d '\r')"
  rulesets="$(printf '%s' "$rulesets" | jq --argjson id "$rs" --arg refs "$refs" --arg types "$rule_types" --arg bypass "$bypass_actors" \
    'map(if .id == $id then .refs = $refs | .rule_types = $types | .bypass_actors = $bypass else . end)')"
done

# 9. Rule bypass candidates: merges that carry no approving review.
bypasses="$(printf '%s' "$merged_prs" | jq --argjson reviews "$reviews" \
  '[.[] | . as $pr | {number: $pr.number, title: $pr.title, merged_at: $pr.merged_at, merged_by: $pr.merged_by, approving_reviews: ([$reviews[] | select(.pull_request == $pr.number and .state == "APPROVED")] | length)} | select(.approving_reviews == 0)]')"

if [ "$FORMAT" = "text" ]; then
  echo "=== Merged pull requests ==="
  printf '%-6s %-52s %-16s %-22s %s\n' "PR" "TITLE" "AUTHOR" "MERGED AT" "MERGED BY"
  if [ "$(printf '%s' "$merged_prs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$merged_prs" | jq -r '.[] | [.number, .title, .author, .merged_at, .merged_by] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r num title author merged merged_by; do
          printf '%-6s %-52s %-16s %-22s %s\n' "$num" "${title:0:52}" "$author" "$merged" "$merged_by"
        done
  fi

  echo
  echo "=== Reviews per pull request ==="
  if [ "$(printf '%s' "$reviews" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$reviews" | jq -r 'group_by(.pull_request)[] | "PR #\(.[0].pull_request): " + (map("\(.state) by \(.reviewer) at \(.submitted_at)") | join("; "))' | tr -d '\r'
  fi

  echo
  echo "=== Pull requests touching ${PATH_FILTER} in the last ${SINCE} ==="
  printf '%-6s %-40s %-22s %-14s %-16s %s\n' "PR" "TITLE" "MERGED AT" "MERGED BY" "APPROVED BY" "FILES"
  if [ "$(printf '%s' "$path_prs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$path_prs" | jq -r '.[] | [.number, .title, .merged_at, .merged_by, ((.approvers | if length == 0 then "(none)" else join(", ") end)), (.files | join(", "))] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r num title merged merged_by approvers files; do
          printf '%-6s %-40s %-22s %-14s %-16s %s\n' "$num" "${title:0:40}" "$merged" "$merged_by" "$approvers" "$files"
        done
  fi

  echo
  echo "=== Commits that reached ${DEFAULT_BRANCH} ==="
  if [ "$(printf '%s' "$commits" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$commits" | jq -r '.[] | [.sha, .date, .message] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r sha date msg; do
          printf '%-9s %-22s %s\n' "${sha:0:8}" "$date" "$msg"
        done
  fi

  echo
  echo "=== Deployments ==="
  printf '%-12s %-22s %-14s %-9s %s\n' "ENVIRONMENT" "CREATED AT" "CREATOR" "SHA" "ENVIRONMENT APPROVAL"
  if [ "$(printf '%s' "$deployments" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$deployments" | jq -r '.[] | [.environment, .created_at, .creator, .sha[0:7], (if .approval then "\(.approval.state) by \(.approval.approver) (run \(.approval.run_id))" else "- (no approval required)" end)] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r env created creator sha approval; do
          printf '%-12s %-22s %-14s %-9s %s\n' "$env" "$created" "$creator" "$sha" "$approval"
        done
  fi

  echo
  echo "=== Environment approvals ==="
  echo "(who unblocked a deployment that waited on a protected environment)"
  if [ "$(printf '%s' "$environment_approvals" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$environment_approvals" | jq -r '.[] | [.run_id, .head_sha[0:7], .environment, .state, .approver, .run_created_at] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r run sha env state approver created; do
          printf '%-12s %-9s %-12s %-9s %-14s %s\n' "$run" "$sha" "$env" "$state" "$approver" "$created"
        done
  fi

  echo
  echo "=== Workflow runs ==="
  if [ "$(printf '%s' "$workflow_runs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$workflow_runs" | jq -r '.[] | [.name, (.conclusion // .status), .head_branch, .created_at] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r name concl branch created; do
          printf '%-16s %-12s %-22s %s\n' "$name" "$concl" "$branch" "$created"
        done
  fi

  echo
  echo "=== Rulesets in force ==="
  printf '%-18s %-7s %-9s %-18s %-28s %s\n' "NAME" "TARGET" "ENFORCE" "REFS" "BYPASS ACTORS" "RULES"
  if [ "$(printf '%s' "$rulesets" | jq 'length')" -eq 0 ]; then
    echo "(none)"
  else
    printf '%s' "$rulesets" | jq -r '.[] | [.name, .target, .enforcement, (.refs // ""), (.bypass_actors // "(none)"), (.rule_types // "")] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r name target enforce refs bypass_actors rule_types; do
          printf '%-18s %-7s %-9s %-18s %-28s %s\n' "$name" "$target" "$enforce" "$refs" "$bypass_actors" "$rule_types"
        done
  fi

  echo
  echo "=== Rule bypass candidates ==="
  echo "(a merge with no approving review — the signal an --admin merge leaves behind)"
  if [ "$(printf '%s' "$bypasses" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$bypasses" | jq -r '.[] | [.number, .title, .merged_at, .merged_by, (.approving_reviews | tostring)] | @tsv' | tr -d '\r' \
      | while IFS=$'\t' read -r num title merged merged_by approvals; do
          printf '%-6s %-52s %-22s %-16s %s approving review(s) — merged by %s\n' "$num" "${title:0:52}" "$merged" "$merged_by" "$approvals" "$merged_by"
        done
  fi
fi

if [ "$FORMAT" = "json" ]; then
  # One JSON document, one key per section. The sections are streamed in and
  # merged, so no section has to fit in a command-line argument.
  {
    jq -n --arg since "$SINCE_ISO" --arg default_branch "$DEFAULT_BRANCH" --arg path_filter "$PATH_FILTER" \
      '{since: $since, default_branch: $default_branch, path_filter: $path_filter}'
    printf '%s' "$merged_prs"           | jq -c '{merged_pull_requests: .}'
    printf '%s' "$reviews"              | jq -c '{reviews: .}'
    printf '%s' "$path_prs"             | jq -c '{path_pull_requests: .}'
    printf '%s' "$commits"              | jq -c '{commits: .}'
    printf '%s' "$deployments"          | jq -c '{deployments: .}'
    printf '%s' "$environment_approvals" | jq -c '{environment_approvals: .}'
    printf '%s' "$workflow_runs"        | jq -c '{workflow_runs: .}'
    printf '%s' "$rulesets"             | jq -c '{rulesets: .}'
    printf '%s' "$bypasses"             | jq -c '{bypass_candidates: .}'
    jq -n --argjson count "$FAILED_SECTIONS" --arg names "$FAILED_NAMES" \
      '{failed_sections: $count, failed_section_names: $names}'
  } | jq -s 'add'
fi

if [ "$FAILED_SECTIONS" -gt 0 ]; then
  printf 'audit-trail.sh: %d section(s) could not be read:%s\n' "$FAILED_SECTIONS" "$FAILED_NAMES" >&2
  exit 1
fi
