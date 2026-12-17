#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# Apply one ruleset JSON file to a list of repositories.
#
# Org-wide rulesets are not available on the Free plan, so this script is the
# stand-in for that Enterprise feature: the policy lives in one file in git,
# and the same file is put on every repository by this loop.
#
# Usage:
#   bash scripts/apply-rulesets.sh <ruleset-file> <owner/repo> [<owner/repo> ...]
#   bash scripts/apply-rulesets.sh --dry-run <ruleset-file> <owner/repo> ...
#
# If a ruleset with the same name already exists on a repository, it is
# updated in place (PUT) instead of being created a second time.
set -uo pipefail

dry_run=0
if [ "${1:-}" = "--dry-run" ]; then
  dry_run=1
  shift
fi

ruleset_file="${1:-}"
[ "$#" -gt 0 ] && shift

if [ -z "$ruleset_file" ] || [ ! -f "$ruleset_file" ] || [ "$#" -eq 0 ]; then
  echo "usage: bash $0 [--dry-run] <ruleset-file> <owner/repo> [<owner/repo> ...]" >&2
  exit 2
fi

name="$(jq -r '.name // empty' "$ruleset_file" 2>/dev/null)"
if [ -z "$name" ]; then
  echo "error: ${ruleset_file} does not contain a top-level \"name\"" >&2
  exit 2
fi

failed=0
for repo in "$@"; do
  if [ "$dry_run" -eq 1 ]; then
    printf 'DRY RUN  %s: would apply ruleset "%s"\n' "$repo" "$name"
    continue
  fi

  # tr -d '\r': Windows jq emits CRLF and a trailing \r breaks the API URL.
  existing_id="$(gh api "repos/${repo}/rulesets" 2>/dev/null \
    | jq -r --arg n "$name" '.[] | select(.name == $n) | .id' 2>/dev/null \
    | tr -d '\r' | head -1)"

  if [ -n "$existing_id" ]; then
    if gh api --method PUT "repos/${repo}/rulesets/${existing_id}" --input "$ruleset_file" >/dev/null 2>&1; then
      printf 'updated  %s: ruleset "%s" (#%s)\n' "$repo" "$name" "$existing_id"
    else
      printf 'FAILED   %s: could not update ruleset "%s" (#%s)\n' "$repo" "$name" "$existing_id" >&2
      failed=1
    fi
  else
    if gh api --method POST "repos/${repo}/rulesets" --input "$ruleset_file" >/dev/null 2>&1; then
      printf 'created  %s: ruleset "%s"\n' "$repo" "$name"
    else
      printf 'FAILED   %s: could not create ruleset "%s"\n' "$repo" "$name" >&2
      failed=1
    fi
  fi
done

exit "$failed"
