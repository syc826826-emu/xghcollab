#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Single source of truth for which GitHub environment the labs target.
#
# Override any value by exporting it before running a lab, e.g.
#   REPO_SLUG=my-org/xghcollab bash curriculum/labs/05-branch-rules/verify.sh
#   XGH_TIER=rehearsal    bash curriculum/labs/verify-all.sh
#
# Nothing here is tied to one person or one machine. Your GitHub identity is
# resolved at run time, and the organization and teammate names are namespaced
# by it — GitHub organization logins and usernames share one global namespace,
# so two people running this curriculum can never collide.

# Callers must source this file as `source "${SCRIPT_DIR}/env.sh" || exit 1`,
# so that a failure here aborts the calling script instead of letting it run
# on with an unset identity.
#
# Which environment the labs target:
#   build     - this repository, wherever you cloned it
#   learner   - the emulated organization you create in Lab 00 (the default)
#   rehearsal - the throwaway organization the labs are rehearsed in
# The tier picks the organization and the repository; every other name below is
# derived from those two, so one switch retargets the whole kit.
: "${XGH_TIER:=learner}"

# Your own GitHub account, taken from the active `gh` session.
#
# This is resolved ONCE per shell and then frozen: the kit always runs as you.
# To act as the teammate for a single command, do NOT switch accounts — use
#   GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
# Export GITHUB_USER=<your-handle> before sourcing to skip the lookup.
: "${GITHUB_USER:=$(gh api user --jq .login 2>/dev/null || true)}"
if [ -z "${GITHUB_USER}" ]; then
  printf 'env.sh: cannot determine your GitHub account.\n' >&2
  printf '  Run `gh auth login` first, or export GITHUB_USER=<your-handle>.\n' >&2
  return 1 2>/dev/null || exit 1
fi
export GITHUB_USER

# Bases for the derived names. GitHub organization logins and usernames are at
# most 39 characters and cannot contain consecutive hyphens, so each base is
# truncated to leave room for its suffix and then stripped of a trailing
# hyphen. "-emu" is 4 characters, "-mate" is 5, "-rehearsal" is 10.
_org_base="${GITHUB_USER:0:32}";     _org_base="${_org_base%-}"
_teach_base="${GITHUB_USER:0:32}";    _teach_base="${_teach_base%-}"
_rehearse_base="${GITHUB_USER:0:29}"; _rehearse_base="${_rehearse_base%-}"

# The teammate simulator account, and the throwaway rehearsal organization.
# Both are derived from your own handle so they are globally unique.
: "${TEACHME:=${_teach_base}-mate}"
: "${REHEARSAL_ORG:=${_rehearse_base}-rehearsal}"

case "$XGH_TIER" in
  build)
    # This repository, wherever it was cloned. Ask `gh` rather than assume.
    : "${ORG_LOGIN:=${_org_base}-emu}"
    : "${REPO_SLUG:=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)}"
    : "${REPO_SLUG:=${GITHUB_USER}/xghcollab}"
    ;;
  learner)
    : "${ORG_LOGIN:=${_org_base}-emu}"
    : "${REPO_SLUG:=${ORG_LOGIN}/xghcollab}"
    ;;
  rehearsal)
    : "${ORG_LOGIN:=${REHEARSAL_ORG}}"
    : "${REPO_SLUG:=${ORG_LOGIN}/xghcollab}"
    ;;
  *)
    printf 'env.sh: unknown XGH_TIER=%s (build|learner|rehearsal)\n' "$XGH_TIER" >&2
    return 1 2>/dev/null || exit 1
    ;;
esac

# The rest of the repository coordinates. ORG and REPO are derived from
# REPO_SLUG, so overriding REPO_SLUG alone still retargets the kit — and every
# name below is derived from ORG, so the sibling repositories always follow the
# organization the tier selected.
: "${ORG:=${REPO_SLUG%%/*}}"
: "${REPO:=${REPO_SLUG##*/}}"
: "${OWNER:=${ORG}}"
: "${TEAM_CORE:=team-core}"
: "${TEAM_PLATFORM:=team-platform}"
: "${TEAM_WEB:=team-web}"
: "${LAB_PREFIX:=lab:}"

# Where the capability probe writes its results. Unique per run, so two
# concurrent probes cannot interleave, and under a writable temp directory.
: "${PROBE_JSON:=${TMPDIR:-${TMP:-/tmp}}/xghcollab-capabilities-$$-${XGH_TIER}.json}"

export XGH_TIER ORG_LOGIN TEACHME REHEARSAL_ORG
export REPO_SLUG ORG REPO OWNER TEAM_CORE TEAM_PLATFORM TEAM_WEB LAB_PREFIX PROBE_JSON

# Where the three org repositories live, for the InnerSource lab.
: "${REPO_API:=${ORG}/platform-api}"
: "${REPO_SHARED:=${ORG}/shared-lib}"
: "${REPO_WEB_APP:=${ORG}/web-app}"
export REPO_API REPO_SHARED REPO_WEB_APP
