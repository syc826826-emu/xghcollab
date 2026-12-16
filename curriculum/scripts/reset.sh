#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Returns the GitHub environment to a clean slate.
# Usage: reset.sh [--dry-run] [--yes]
#
# Removes: the issues labelled lab:*, the lab branches (the feat/, fix/, docs/,
#          chore/, hotfix/ and lab/ families), the labels lab:*, the v1.4
#          milestone, the lab project, the lab rulesets (main-protection and
#          hotfix-track) and the lab environments (staging and production).
# Does NOT touch: git history, releases, packages, the organization itself, and
#          any ruleset or environment you created by hand.
#
# Every destructive group asks for confirmation first. --yes answers yes to all
# of them, which is what a scripted reset needs. The script exits non-zero if a
# step failed or a group was skipped, so "Reset complete." is never printed over
# an environment that is still dirty.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./env.sh
source "${SCRIPT_DIR}/env.sh" || exit 1

# The names the labs create. Anything else in the repository is left alone.
LAB_RULESETS="main-protection hotfix-track"
LAB_ENVIRONMENTS="staging production"
LAB_MILESTONE="v1.4"
PROJECT_TITLE_PREFIX="Northwind"
# The branch families the labs actually create.
BRANCH_PATTERN='^(feat|fix|docs|chore|hotfix|lab)/'

DRY=0
ASSUME_YES=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1; shift ;;
    --yes|-y)  ASSUME_YES=1; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

# The lab names as JSON arrays, so jq can test membership.
ruleset_names="$(printf '%s\n' $LAB_RULESETS | jq -R . | jq -s .)"
environment_names="$(printf '%s\n' $LAB_ENVIRONMENTS | jq -R . | jq -s .)"

FAILED_STEPS=0
SKIPPED_GROUPS=0
WARNINGS=0
CLOSED_ISSUES=0
DELETED_BRANCHES=0
DELETED_LABELS=0
DELETED_MILESTONES=0
DELETED_RULESETS=0
DELETED_ENVIRONMENTS=0
DELETED_PROJECTS=0

# What the script says it did. A dry run says what it would do.
if [ "$DRY" -eq 1 ]; then
  ISSUE_VERB="would close"; DELETE_VERB="would delete"
else
  ISSUE_VERB="closed";        DELETE_VERB="deleted"
fi

run() {
  # run <command...> — perform a write, or print it when --dry-run is given.
  if [ "$DRY" -eq 1 ]; then
    printf 'DRY-RUN  %s\n' "$*"
    return 0
  fi
  "$@"
}

confirm() {
  # confirm <question> — ask before a destructive group. --yes answers yes.
  if [ "$ASSUME_YES" -eq 1 ]; then
    return 0
  fi
  printf '%s [y/N] ' "$1"
  local reply=""
  if ! read -r reply; then
    reply=""
  fi
  case "$reply" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

skip_group() {
  printf '  skipped: %s\n' "$1"
  SKIPPED_GROUPS=$((SKIPPED_GROUPS + 1))
}

fail_step() {
  printf '  FAILED: %s\n' "$1" >&2
  FAILED_STEPS=$((FAILED_STEPS + 1))
}

echo "Resetting ${REPO_SLUG} (dry-run=$DRY)"

# 1. Close the issues the labs labelled. The label predicate is a prefix test:
#    the labs label issues lab:01, lab:02, ... and LAB_PREFIX is "lab:".
if ! issues="$(gh api --paginate --slurp "repos/${REPO_SLUG}/issues?state=open&per_page=100" 2>/dev/null \
  | jq --arg pfx "$LAB_PREFIX" '[.[][] | select(has("pull_request") | not) | select(.labels | map(.name) | any(startswith($pfx))) | .number]')"; then
  fail_step "list the lab issues"
  issues='[]'
fi
issue_count="$(printf '%s' "$issues" | jq 'length')"
if confirm "Close ${issue_count} issue(s) labelled ${LAB_PREFIX}*?"; then
  for num in $(printf '%s' "$issues" | jq -r '.[]'); do
    if run gh api --method PATCH "repos/${REPO_SLUG}/issues/${num}" -f state=closed --silent; then
      CLOSED_ISSUES=$((CLOSED_ISSUES + 1))
      printf '  %s issue #%s\n' "$ISSUE_VERB" "$num"
    else
      fail_step "close issue #${num}"
    fi
  done
  printf '  %s issue(s) closed\n' "$CLOSED_ISSUES"
else
  skip_group "closing the lab issues"
fi

# 2. Delete the lab branches.
if ! branches="$(gh api --paginate --slurp "repos/${REPO_SLUG}/branches?per_page=100" 2>/dev/null \
  | jq -r --arg pat "$BRANCH_PATTERN" '.[][] | .name | select(test($pat))')"; then
  fail_step "list the branches"
  branches=""
fi
branch_count="$(printf '%s\n' "$branches" | grep -c . 2>/dev/null)"
branch_count="${branch_count:-0}"
if confirm "Delete ${branch_count} lab branch(es)?"; then
  for br in $branches; do
    if run gh api --method DELETE "repos/${REPO_SLUG}/git/refs/heads/${br}" --silent; then
      DELETED_BRANCHES=$((DELETED_BRANCHES + 1))
      printf '  %s branch %s\n' "$DELETE_VERB" "$br"
    else
      fail_step "delete branch ${br}"
    fi
  done
  printf '  %s branch(es) deleted\n' "$DELETED_BRANCHES"
else
  skip_group "deleting the lab branches"
fi

# 3. Delete the lab labels.
if ! labels="$(gh api --paginate --slurp "repos/${REPO_SLUG}/labels?per_page=100" 2>/dev/null \
  | jq -r --arg pfx "$LAB_PREFIX" '.[][] | .name | select(startswith($pfx))')"; then
  fail_step "list the labels"
  labels=""
fi
label_count="$(printf '%s\n' "$labels" | grep -c . 2>/dev/null)"
label_count="${label_count:-0}"
if confirm "Delete ${label_count} label(s) named ${LAB_PREFIX}*?"; then
  for lbl in $labels; do
    if run gh api --method DELETE "repos/${REPO_SLUG}/labels/${lbl}" --silent; then
      DELETED_LABELS=$((DELETED_LABELS + 1))
      printf '  %s label %s\n' "$DELETE_VERB" "$lbl"
    else
      fail_step "delete label ${lbl}"
    fi
  done
  printf '  %s label(s) deleted\n' "$DELETED_LABELS"
else
  skip_group "deleting the lab labels"
fi

# 4. Delete the lab milestone. Lab 02 creates it, so the reset has to take it
#    down again.
if ! milestones="$(gh api --paginate --slurp "repos/${REPO_SLUG}/milestones?state=all&per_page=100" 2>/dev/null \
  | jq -r --arg title "$LAB_MILESTONE" '.[][] | select(.title == $title) | .number')"; then
  fail_step "list the milestones"
  milestones=""
fi
milestone_count="$(printf '%s\n' "$milestones" | grep -c . 2>/dev/null)"
milestone_count="${milestone_count:-0}"
if confirm "Delete ${milestone_count} milestone(s) titled ${LAB_MILESTONE}?"; then
  for ms in $milestones; do
    if run gh api --method DELETE "repos/${REPO_SLUG}/milestones/${ms}" --silent; then
      DELETED_MILESTONES=$((DELETED_MILESTONES + 1))
      printf '  %s milestone %s (%s)\n' "$DELETE_VERB" "$ms" "$LAB_MILESTONE"
    else
      fail_step "delete milestone ${ms}"
    fi
  done
  printf '  %s milestone(s) deleted\n' "$DELETED_MILESTONES"
else
  skip_group "deleting the lab milestone"
fi

# 5. Delete the lab rulesets only. A ruleset you created by hand is not ours
#    to remove.
if ! rulesets="$(gh api --paginate --slurp "repos/${REPO_SLUG}/rulesets?per_page=100" 2>/dev/null \
  | jq -r --argjson names "$ruleset_names" '.[][] | select(.name as $n | $names | index($n)) | "\(.id)\t\(.name)"')"; then
  fail_step "list the rulesets"
  rulesets=""
fi
ruleset_count="$(printf '%s\n' "$rulesets" | grep -c . 2>/dev/null)"
ruleset_count="${ruleset_count:-0}"
if confirm "Delete ${ruleset_count} lab ruleset(s)?"; then
  while IFS=$'\t' read -r rsid rsname; do
    [ -z "$rsid" ] && continue
    if run gh api --method DELETE "repos/${REPO_SLUG}/rulesets/${rsid}" --silent; then
      DELETED_RULESETS=$((DELETED_RULESETS + 1))
      printf '  %s ruleset %s (%s)\n' "$DELETE_VERB" "$rsname" "$rsid"
    else
      fail_step "delete ruleset ${rsname}"
    fi
  done <<< "$rulesets"
  printf '  %s ruleset(s) deleted\n' "$DELETED_RULESETS"
else
  skip_group "deleting the lab rulesets"
fi

# 6. Delete the lab environments only.
if ! environments="$(gh api --paginate --slurp "repos/${REPO_SLUG}/environments?per_page=100" 2>/dev/null \
  | jq -r --argjson names "$environment_names" '.[] | .environments[] | select(.name as $n | $names | index($n)) | .name')"; then
  fail_step "list the environments"
  environments=""
fi
environment_count="$(printf '%s\n' "$environments" | grep -c . 2>/dev/null)"
environment_count="${environment_count:-0}"
if confirm "Delete ${environment_count} lab environment(s)?"; then
  for env in $environments; do
    if run gh api --method DELETE "repos/${REPO_SLUG}/environments/${env}" --silent; then
      DELETED_ENVIRONMENTS=$((DELETED_ENVIRONMENTS + 1))
      printf '  %s environment %s\n' "$DELETE_VERB" "$env"
    else
      fail_step "delete environment ${env}"
    fi
  done
  printf '  %s environment(s) deleted\n' "$DELETED_ENVIRONMENTS"
else
  skip_group "deleting the lab environments"
fi

# 7. Delete the lab project. It may live under your own account or under the
#    organization, so both are searched.
for owner in "@me" "$OWNER"; do
  if ! projects="$(gh project list --owner "$owner" --format json 2>/dev/null \
    | jq -r --arg pfx "$PROJECT_TITLE_PREFIX" '.projects[]? | select(.title | startswith($pfx)) | .number')"; then
    printf '  warning: could not list the projects owned by %s\n' "$owner" >&2
    WARNINGS=$((WARNINGS + 1))
    continue
  fi
  for pid in $projects; do
    if confirm "Delete project ${pid} (owned by ${owner})?"; then
      # stdin is closed for this call: if gh ever asks anything, the reset
      # fails visibly instead of waiting for an answer nobody is there to give.
      if run gh project delete "$pid" --owner "$owner" </dev/null; then
        DELETED_PROJECTS=$((DELETED_PROJECTS + 1))
        printf '  %s project %s (owner %s)\n' "$DELETE_VERB" "$pid" "$owner"
      else
        fail_step "delete project ${pid}"
      fi
    else
      skip_group "deleting project ${pid}"
    fi
  done
done
printf '  %s project(s) deleted\n' "$DELETED_PROJECTS"

echo
if [ "$DRY" -eq 1 ]; then
  echo "Dry run — the counts below are what would happen. Nothing was changed."
fi
echo "Reset summary for ${REPO_SLUG}:"
printf '  issues closed:        %s\n' "$CLOSED_ISSUES"
printf '  branches deleted:     %s\n' "$DELETED_BRANCHES"
printf '  labels deleted:       %s\n' "$DELETED_LABELS"
printf '  milestones deleted:   %s\n' "$DELETED_MILESTONES"
printf '  rulesets deleted:     %s\n' "$DELETED_RULESETS"
printf '  environments deleted: %s\n' "$DELETED_ENVIRONMENTS"
printf '  projects deleted:     %s\n' "$DELETED_PROJECTS"
printf '  steps failed:         %s\n' "$FAILED_STEPS"
printf '  groups skipped:       %s\n' "$SKIPPED_GROUPS"
printf '  warnings:             %s\n' "$WARNINGS"

if [ "$FAILED_STEPS" -gt 0 ]; then
  printf '\nReset finished with %s failed step(s). Git history, releases and packages were not touched.\n' "$FAILED_STEPS" >&2
  exit 1
fi
if [ "$SKIPPED_GROUPS" -gt 0 ]; then
  printf '\nReset finished with %s skipped group(s) — the environment is not fully clean.\n' "$SKIPPED_GROUPS" >&2
  exit 1
fi

if [ "$WARNINGS" -gt 0 ]; then
  printf '\nReset finished with %s warning(s). Git history, releases and packages were not touched.\n' "$WARNINGS" >&2
  exit 1
fi

echo
echo "Reset complete. Git history, releases and packages were not touched."
