> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# GitHub Collaboration Lab Curriculum — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete 12-lab curriculum kit in `xghcollab` — a substrate service, the curriculum scaffolding, per-lab `README.md`/`hints.md`/`verify.sh`, repo platform configuration, and meta docs — proven end-to-end, with the learner's own environment left pristine for the real run.

**Architecture:** Three layers, all inside this repository.

- **Substrate** (`src/`, `tests/`, tooling configs) — a small but real TypeScript service, `orders-api`. Labs mutate it, so review, CI, security and release labs have real code to bite on.
- **Kit** (`curriculum/`) — what the learner reads and runs: meta docs, per-lab files, and helper scripts.
- **Platform** (`.github/`) — the repository's own collaboration configuration, seeded *permissive* and progressively tightened by the labs.

**Environment state is modelled in three tiers:** the *build* environment (this repo, owned by you), the *rehearsal* environment (a throwaway org, used to prove every lab works, then deleted), and the *learner* environment (the emulated org, left pristine so the learner's own git history tells the story of the 12 labs). A single `curriculum/scripts/env.sh` selects which one every script and lab targets and resolves your GitHub identity at run time, so the same kit works on any machine, under any account, with nothing to edit.

**Tech Stack:** TypeScript 5 (strict, ESM) · Node 24 · pnpm 10 · Vitest · ESLint 9 (flat config) · Prettier 3 · GitHub CLI 2 · Bash (Git Bash on Windows)

**Source spec:** `curriculum/specs/2026-12-11-github-collaboration-labs-design.md`

---

## Global Constraints

These apply to every task. Each task's steps implicitly include them.

1. **No hardcoded org/repo/team names.** Every script and lab reads them from `curriculum/scripts/env.sh`. The organization login and the teammate handle are *derived* from your GitHub account at run time — GitHub organization logins and usernames share one global namespace, so a fixed name would be unusable by a second learner. The only fixed names that may appear in a lab are the repository (`xghcollab`) and the three team slugs (`team-core`, `team-platform`, `team-web`), which are scoped to the organization and therefore collision-free.
2. **Windows-first bash.** Scripts run under Git Bash. No GNU-only `sed -i`; use `sed -i.bak` and delete the backup, or write to a temp file. Always use forward slashes. Quote every path containing `[` or `]`.
3. **Training banner.** Every file under `curriculum/` begins with the exact line:
   `> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.`
   Exception: `curriculum/scripts/*.sh` and `curriculum/labs/*/verify.sh` begin with a `#` comment carrying the same sentence, because a `#` comment keeps the file executable.
4. **Doc provenance footer.** Every file under `docs/` ends with the exact line:
   `<!-- produced-by: Lab NN — lab-name -->`
   `NN` is the zero-padded lab number, `lab-name` the lab directory name.
5. **Conventional Commits.** Every commit message is `<type>: <description>` with type in `feat|fix|refs|docs|test|chore|perf|ci`. No attribution trailer — attribution is disabled globally in this user's configuration.
6. **No real credentials, ever.** The Lab 11 "secret" is a structurally valid but obviously fake Stripe-format key that the learner **types themselves** — it never appears literally in this document. It must not: this document is committed to a repository with secret-scanning push protection enabled, and a literal credential-shaped string here blocks the plan's own push. (It did, once; this plan was rewritten because of it.) The lab's success condition is that the push is **rejected**; if a push ever succeeds, the lab fails and the string must be removed immediately.
7. **Every `gh` write is explicit about its target** — always pass `--repo "$REPO_SLUG"` or an explicit `repos/{owner}/{repo}` path. Never rely on an inferred default.
8. **Verification scripts are idempotent** — running one twice yields the same result and never errors out on the second run. They assert **GitHub-side state**, not merely local file existence, and exit non-zero if any assertion fails.
9. **No destructive git operations.** No `git push --force`, no `git reset --hard` on `main`, no history rewriting, no `git clean -fdx` on the working tree. Demonstrating a *rejected* force-push is allowed and is taught in Lab 05 — the prohibition is on the operation succeeding, not on the attempt.
10. **Git transport.** `git config http.version HTTP/1.1` must be set before any fetch/push (see Task 0.1). Without it, `git fetch` fails intermittently with `OpenSSL SSL_read: Connection was reset`.
11. **Token scopes.** `gh` must be refreshed with the `project` and `admin:org` scopes before Lab 00: `gh auth refresh -s project,admin:org`. Verified needed: `gh project list` currently fails with `your authentication token is missing required scopes [read:project]`. The organization-administration calls (creating teams, inviting the teammate, granting team access, deleting the rehearsal organization) additionally require that you be the organization's **owner** — a scope alone is not sufficient.
12. **Labels and branches are namespaced.** Issues carry `lab:NN`; milestones are `v1.4`; cleanup is one script: `curriculum/scripts/reset.sh`. *Learner* branches use a purpose prefix — `feat/…`, `fix/…`, `docs/…`, `chore/…`, `hotfix/…`, `lab/…` — which Lab 07 makes CI enforce. *Kit* branches (anything the curriculum itself creates) use `lab/NN-slug`.
13. **No machine-specific or account-specific literals.** No absolute local path, no personal account handle and no fixed organization login appears anywhere in the kit. Local paths are derived at run time (`git rev-parse --show-toplevel`); GitHub identities come from `env.sh`; the static files that must name the organization carry a `{{ORG_LOGIN}}` placeholder that `setup.md` instantiates once. The kit is forked by other people: it must work for someone whose folder layout, account name and organization name are all different from the author's.

---

## Phase 0 — Preflight

### Task 0.1: Repository hygiene and transport reliability

**Files:**
- Create: `.gitattributes`
- Modify: `.gitignore` (replace the .NET template with a Node/TypeScript template, keeping the useful patterns)
- Modify: local `.git/config` (not committed — a setup step instead)

**Interfaces:**
- Consumes: nothing
- Produces: `.gitattributes` (LF normalisation for all text files), a `.gitignore` that excludes `node_modules/`, `.pnpm-store/`, `dist/`, `build/`, `coverage/`, `.vitest/`, `.env`, `*.tsbuildinfo`, `*.log`, and `*.stackdump`

- [ ] **Step 1: Create `.gitattributes`**

```
* text=auto eol=lf

*.ps1 text eol=crlf
*.cmd text eol=crlf
*.bat text eol=crlf

*.png binary
*.jpg binary
*.gif binary
*.ico binary
*.pdf binary
*.woff binary
*.woff2 binary
```

Rationale: the previous commit emitted `warning: LF will be replaced by CRLF`. With `* text=auto eol=lf`, scripts and YAML stay LF in the working tree on Windows, so `.sh` files execute and workflow YAML never gains carriage returns.

- [ ] **Step 2: Replace `.gitignore`**

```gitignore
# Dependencies
node_modules/
.pnpm-store/

# Build output
dist/
build/
*.tsbuildinfo

# Test output
coverage/
.vitest/

# Environment / secrets
.env
.env.*
!.env.example

# Logs
*.log
npm-debug.log*
pnpm-debug.log*

# Editors
.vscode/*
!.vscode/extensions.json
.idea/
*.swp
~$*
*~

# OS
.DS_Store
Thumbs.db

# Local agent/tool state
.claude/settings.local.json
```

- [ ] **Step 3: Set the HTTP transport in the local git config and prove it**

```bash
git config http.version HTTP/1.1
git config http.postBuffer 524288000
```

- [ ] **Step 4: Verify the transport is now stable**

Run:
```bash
for i in 1 2 3 4 5; do git fetch origin 2>&1 | tail -1; done
```
Expected: no output at all on every iteration (fetch is silent when already up to date). Before this change the same loop produced `fatal: unable to access ...: OpenSSL SSL_read: Connection was reset` on most iterations.

- [ ] **Step 5: Commit**

```bash
git add .gitattributes .gitignore
git commit -m "chore: normalise line endings and scope gitignore to the node toolchain"
```

---

### Task 0.2: GitHub capability probe script

This is the tool that produces `curriculum/enterprise-mapping.md`, and the tool Lab 00 has the learner run. It must work on both the build and learner environments.

**Files:**
- Create: `curriculum/scripts/env.sh`
- Create: `curriculum/scripts/probe-capabilities.sh`

**Interfaces:**
- Consumes: `gh` authenticated with `repo`, `read:org`, `project`
- Produces:
  - `env.sh` — exports `XGH_TIER` (which environment is targeted: `build`, `learner` or `rehearsal`), `GITHUB_USER` (your account, auto-detected from the active `gh` session), `ORG_LOGIN` (the organization the current tier targets, derived from it), `TEACHME` (the teammate handle, derived from it), `REHEARSAL_ORG`, `REPO_SLUG`, `ORG`, `REPO`, `OWNER`, `TEAM_CORE`, `TEAM_PLATFORM`, `TEAM_WEB`, `LAB_PREFIX`, `PROBE_JSON` (path to write results), `REPO_API`, `REPO_SHARED`, `REPO_WEB_APP` (the three sibling repositories, derived from `ORG`)
  - `probe-capabilities.sh` — exits 0 if the probe ran; writes a JSON document to `$PROBE_JSON`; prints a human-readable table

- [ ] **Step 1: Create `curriculum/scripts/env.sh`**

```bash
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
```

- [ ] **Step 2: Create `curriculum/scripts/probe-capabilities.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# Probes which GitHub collaboration capabilities are actually available to this
# repository and organization right now. Writes a JSON document to $PROBE_JSON
# (env.sh owns that path; this script only truncates and writes it) and prints
# a human-readable table.
#
# ------------------------------------------------------------------
# HOW A ROW IS JUDGED
# ------------------------------------------------------------------
# Every row captures BOTH the command's exit status and its output, and is
# judged on the capability's VALUE, not merely on "the command did not
# crash". Four kinds of row:
#
#   presence    the command must succeed (exit 0).
#   value       the command must succeed AND print one of the expected values
#               (case-insensitive). Used where the platform reports the
#               capability's state as a value - `true`, `enabled`, ...
#   capability  the endpoint must answer at all. A 404 means "the feature
#               exists but is not configured here"; a 401/403 means the plan
#               or the token forbids it, and only that is BLOCKED.
#   enterprise  a plan-gated capability: if it answers, AVAILABLE; if the
#               platform refuses it with 403 or 404, ENTERPRISE-ONLY.
#
# Verdicts: AVAILABLE / BLOCKED / ENTERPRISE-ONLY
#
# ------------------------------------------------------------------
# ROW -> SPEC SECTION 8 FIDELITY MATRIX
# ------------------------------------------------------------------
# curriculum/enterprise-mapping.md is written from this output, so each row
# names the section 8 matrix row of the design spec it answers:
#
#   rulesets                 -> Rulesets (repo-level)
#   branch-protection        -> Branch protection
#   environments             -> Actions, environments, required reviewers, deployments
#   actions                  -> Actions, environments, required reviewers, deployments
#   secret-push-prot         -> Dependabot alerts, CodeQL, secret scanning + push protection
#   codeql                   -> Dependabot alerts, CodeQL, secret scanning + push protection
#   discussions              -> Discussions
#   code-owner-review        -> Required code-owner review          (Lab 00 verifies empirically)
#   branch-push-restrictions -> Branch push restrictions             (Lab 00 verifies empirically)
#   ruleset-bypass-lists     -> Rulesets - bypass lists              (Lab 00 verifies empirically)
#   projects                 -> Projects v2, custom fields, iterations, views
#   teams                    -> Issues, issue types, sub-issues, dependencies
#   org-rulesets             -> Rulesets - org-wide, targeting many repos
#   org-audit                -> Org audit log / audit-log streaming
#
# The three rows marked "Lab 00 verifies empirically" are the capabilities the
# design spec singles out for the learner's own Lab 00 check. They are probed
# here so the table pasted into curriculum/enterprise-mapping.md reports the
# real answer instead of a recollection.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./env.sh
# A failed source must abort the probe with env.sh's own message, not leave
# GITHUB_USER unset and die later with "PROBE_JSON: unbound variable".
source "${SCRIPT_DIR}/env.sh" || exit 1

# env.sh owns the path; the probe only truncates and writes it.
: > "$PROBE_JSON"

ROWS=()
REPO_REACHABLE=""
ORG_REACHABLE=""

# --- helpers ---------------------------------------------------------------

collapse() { # collapse <text> -> one line, runs of whitespace squeezed
  printf '%s' "$1" | tr '\n\r\t' ' ' | tr -s ' ' | sed -e 's/^ *//' -e 's/ *$//'
}

shorten() { # shorten <text> -> at most 200 characters
  printf '%s' "$1" | cut -c1-200
}

json_str() { # json_str <text> -> JSON string body (quotes/backslashes escaped)
  printf '%s' "$1" \
    | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' -e 's/\r/\\r/g' \
    | tr -d '\000-\010\013\014\016-\037'
}

repo_reachable() { # is the probed repository itself reachable?
  if [ -z "$REPO_REACHABLE" ]; then
    if gh api "repos/${REPO_SLUG}" >/dev/null 2>&1; then REPO_REACHABLE=yes; else REPO_REACHABLE=no; fi
  fi
  [ "$REPO_REACHABLE" = "yes" ]
}

org_reachable() { # is the probed organization itself reachable?
  if [ -z "$ORG_REACHABLE" ]; then
    if gh api "orgs/${ORG}" >/dev/null 2>&1; then ORG_REACHABLE=yes; else ORG_REACHABLE=no; fi
  fi
  [ "$ORG_REACHABLE" = "yes" ]
}

value_is() { # value_is <got> <expected|expected|...>
  local got e
  got="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  while IFS= read -r e; do
    [ -z "$e" ] && continue
    e="$(printf '%s' "$e" | tr '[:upper:]' '[:lower:]')"
    if [ "$got" = "$e" ]; then return 0; fi
  done <<EOF
$(printf '%s' "$2" | tr '|' '\n')
EOF
  return 1
}

emit() { # emit <key> <label> <verdict> <value>
  local key="$1" label="$2" verdict="$3" value="$4"
  printf '%-36s %-16s %s\n' "$label" "$verdict" "$(printf '%s' "$value" | cut -c1-70)"
  ROWS+=("{\"key\":\"$(json_str "$key")\",\"label\":\"$(json_str "$label")\",\"value\":\"$(json_str "$value")\",\"verdict\":\"$(json_str "$verdict")\"}")
}

probe_row() { # probe_row <key> <label> <kind> <expected> <gate> <command...>
  local key="$1" label="$2" kind="$3" expected="$4" gate="$5"
  shift 5
  local raw="" rc=0 http="" first="" value="" verdict="BLOCKED"

  # The target itself must be reachable before a capability verdict means
  # anything: a 404 from a repository that does not exist yet is not a
  # statement about the platform.
  case "$gate" in
    repo)
      if ! repo_reachable; then
        emit "$key" "$label" "BLOCKED" "repository ${REPO_SLUG} is not reachable"
        return 0
      fi
      ;;
    org)
      if ! org_reachable; then
        emit "$key" "$label" "BLOCKED" "organization ${ORG} is not reachable"
        return 0
      fi
      ;;
  esac

  raw="$("$@" 2>&1)" || rc=$?
  if [[ "$raw" =~ \(HTTP\ ([0-9]{3})\) ]]; then http="${BASH_REMATCH[1]}"; fi
  first="$(printf '%s' "$raw" | head -n 1)"
  first="$(collapse "$first")"

  case "$kind" in
    presence)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        value="reachable"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
    value)
      if [ "$rc" -ne 0 ]; then
        verdict="BLOCKED"
        value="$(shorten "$first")"
      elif [ -z "$first" ]; then
        verdict="BLOCKED"
        value="(no value reported)"
      elif value_is "$first" "$expected"; then
        verdict="AVAILABLE"
        value="$first"
      else
        verdict="BLOCKED"
        value="$first"
      fi
      ;;
    capability)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        case "$first" in
          true | false) value="reachable ($first)" ;;
          *)
            if printf '%s' "$first" | grep -Eq '^[A-Za-z0-9._-]{1,40}$'; then
              value="reachable ($first)"
            else
              value="reachable"
            fi
            ;;
        esac
      elif [ "$http" = "404" ]; then
        # The endpoint answered: the feature exists but is not configured here.
        verdict="AVAILABLE"
        value="reachable, not configured (HTTP 404)"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
    enterprise)
      if [ "$rc" -eq 0 ]; then
        verdict="AVAILABLE"
        value="reachable"
      elif [ "$http" = "403" ] || [ "$http" = "404" ]; then
        verdict="ENTERPRISE-ONLY"
        value="paid plan required (HTTP ${http})"
      else
        verdict="BLOCKED"
        value="$(shorten "$first")"
      fi
      ;;
  esac

  emit "$key" "$label" "$verdict" "$value"
}

printf '%-36s %-16s %s\n' "CAPABILITY" "VERDICT" "VALUE"
printf '%s\n' "--------------------------------------------------------------------------------"

# Repository-level capabilities.
probe_row rulesets                 "rulesets API (repo level)"        presence   ""         repo gh api "repos/${REPO_SLUG}/rulesets"
probe_row branch-protection        "branch protection"                 capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection"
probe_row environments             "environments (repo level)"         presence   ""         repo gh api "repos/${REPO_SLUG}/environments"
probe_row actions                  "actions enabled"                   value      "true"     repo gh api "repos/${REPO_SLUG}/actions/permissions" --jq .enabled
probe_row secret-push-prot         "secret push protection enabled"    value      "enabled"  repo gh api "repos/${REPO_SLUG}" --jq .security_and_analysis.secret_scanning_push_protection.status
probe_row codeql                   "code scanning enabled"             value      "enabled"  repo gh api "repos/${REPO_SLUG}" --jq .security_and_analysis.code_scanning.status
probe_row discussions              "discussions enabled"                value      "true"     repo gh api "repos/${REPO_SLUG}" --jq .has_discussions
probe_row code-owner-review        "required code-owner review"        capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection/required_pull_request_reviews" --jq .require_code_owner_review
probe_row branch-push-restrictions "branch push restrictions"           capability ""         repo gh api "repos/${REPO_SLUG}/branches/main/protection/restrictions"
probe_row ruleset-bypass-lists     "ruleset bypass lists"              capability ""         repo gh api "repos/${REPO_SLUG}/rulesets" --jq '[.[] | (.bypass_actors // []) | length] | add // 0'

# Organization-level capabilities. The organization does not exist until Lab 00
# creates it, so these rows report BLOCKED until then - which is a statement
# about the environment, not about the platform.
probe_row teams                    "teams"                             presence   ""         org  gh api "orgs/${ORG}/teams"
probe_row org-rulesets             "org-wide rulesets"                 enterprise ""         org  gh api "orgs/${ORG}/rulesets"
probe_row org-audit                "org audit log"                     enterprise ""         org  gh api "orgs/${ORG}/audit-log"

# Projects (v2) live under the organization owner. There is exactly one
# projects row: --owner "$OWNER" and --owner "$ORG" are the same query,
# because OWNER is derived from ORG. This row needs the `read:project`
# scope; without it `gh` refuses and the row is BLOCKED with that message.
probe_row projects                 "projects (needs read:project scope)" presence  ""        none gh project list --owner "$OWNER" --format json

# One JSON document: [{"key":…,"label":…,"value":…,"verdict":…}, …]
{
  printf '['
  first=1
  for row in ${ROWS[@]+"${ROWS[@]}"}; do
    if [ "$first" -eq 1 ]; then first=0; else printf ','; fi
    printf '%s' "$row"
  done
  printf ']\n'
} > "$PROBE_JSON"

printf '\nJSON written to %s\n' "$PROBE_JSON"
```

- [ ] **Step 3: Run the probe against the current repo and confirm it does not crash**

Run:
```bash
XGH_TIER=build bash curriculum/scripts/probe-capabilities.sh
```
Expected: the script runs to completion and prints a table. The `build` tier points the
probe at **this** repository, wherever you cloned it, so the repository-level rows
report the real state of your checkout. The organization-level rows target an
organization that does not exist yet (`$ORG_LOGIN` — your emulated org is not created
until Lab 00) and will report `BLOCKED`; that is expected before Lab 00 runs. The
`projects` row will report `BLOCKED` with the message about the missing `read:project`
scope, because the token does not yet carry it.

Run it a second time with no tier set:

```bash
bash curriculum/scripts/probe-capabilities.sh
```

Expected: the same table, except the repository-level rows now target
`${ORG_LOGIN}/xghcollab`, which does not exist yet, so they report `BLOCKED` too.
That is the point of the two tiers — it shows what the labs will see before and
after the transfer.

- [ ] **Step 4: Commit**

```bash
git add curriculum/scripts/env.sh curriculum/scripts/probe-capabilities.sh
git commit -m "feat: add curriculum env config and GitHub capability probe"
```

---

### Task 0.3: Portability contract

**Why this task exists.** The curriculum is published in a public repository and
forked by other people. Each fork runs on a different machine, under a different
GitHub account, in a different folder. Nothing in the kit may assume otherwise.
This task writes the rules down once; every later task obeys them.

**Files:**
- Create: `curriculum/PORTABILITY.md`

**Interfaces:**
- Consumes: `curriculum/scripts/env.sh` (Task 0.2)
- Produces: `curriculum/PORTABILITY.md` — the contract, stated once, for the learner, for anyone who forks the kit, and for the agents implementing this plan

- [ ] **Step 1: Write `curriculum/PORTABILITY.md`**

````markdown
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Portability

This kit is meant to be forked. It runs on your machine, under your GitHub
account, in whatever folder you cloned it into. Five rules keep that true.

## 1. Your GitHub identity is resolved, never written down

`curriculum/scripts/env.sh` asks `gh` who you are and derives everything else
from the answer:

| Variable | Meaning | Default |
|---|---|---|
| `GITHUB_USER` | your GitHub account | detected from the active `gh` session |
| `ORG_LOGIN` | the organization the current tier targets | `${GITHUB_USER:0:32}-emu` |
| `TEACHME` | the teammate simulator account | `${GITHUB_USER:0:32}-mate` |
| `REHEARSAL_ORG` | the throwaway rehearsal organization | `${GITHUB_USER:0:29}-rehearsal` |
| `REPO_SLUG` | the repository the labs target | `${ORG_LOGIN}/xghcollab` |
| `XGH_TIER` | which environment is targeted | `learner` (also `build`, `rehearsal`) |

**Why the names are derived rather than fixed.** GitHub organization logins and
usernames share a single global namespace. If this curriculum hard-coded
`xghcollab-emu`, exactly one person on earth could ever use it — everyone else
would fail at Lab 00 with a name-taken error. Deriving the names from your
account makes a collision impossible, and means a fork works with no edit at all.

**Why the bases are truncated.** GitHub organization logins and usernames are at
most 39 characters, so each base is cut to leave room for its suffix — 32 for
`-emu` (36 characters) and `-mate` (37), 29 for `-rehearsal` (39). A trailing
hyphen is then stripped, because GitHub rejects two hyphens in a row.

To pin your identity for a whole terminal session and skip the lookup:

```bash
export GITHUB_USER="$(gh api user --jq .login)"
```

**The kit always runs as you.** `GITHUB_USER` is resolved once per shell and
then frozen, so `gh auth switch --user "$TEACHME"` does **not** change what the
labs target — they keep pointing at your own organization, which is what you
want. To act as the teammate for a single command, do not switch accounts: pass
the teammate's token instead.

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

**Which environment is targeted.** `XGH_TIER` picks the organization and the
repository; every other name is derived from those two, so one switch retargets
the whole kit:

| Tier | Targets |
|---|---|
| `learner` (default) | the emulated organization you create in Lab 00 |
| `build` | this repository, wherever you cloned it |
| `rehearsal` | the throwaway organization the labs are rehearsed in |

```bash
XGH_TIER=rehearsal bash curriculum/labs/verify-all.sh
```

## 2. Local paths are found, never assumed

Never write an absolute path into a script or a document. Find the repository
root at run time:

```bash
git rev-parse --show-toplevel
```

Scripts locate themselves the same way:

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

## 3. Static files that must name the organization use a placeholder

A file committed to the repository cannot read a shell variable. Every such file
carries a `{{ORG_LOGIN}}` placeholder instead of a literal, and the value is
substituted once:

| File | Written by | Placeholder substituted |
|---|---|---|
| `.github/ISSUE_TEMPLATE/config.yml` | the kit (Task 2.2) | `curriculum/setup.md` §6, during Lab 00 |
| `.github/CODEOWNERS` | you, in Lab 07 | you, when you write the file |

If you add a file that must name the organization, give it the same
placeholder — never a literal login.

## 4. Every script is Bash, and runs under Git Bash on Windows

`curriculum/scripts/*.sh` and every lab's `verify.sh` are Bash 4 scripts. On
Windows they run in the Git Bash that ships with Git for Windows. Two rules
follow, and both are Windows-specific failure modes:

- **Invoke them as `bash path/to/script.sh`.** Do not rely on the executable
  bit: git does not record it on Windows, so `./script.sh` works for one person
  and fails for the next.
- **Keep line endings LF.** A CRLF shebang makes bash fail with
  `\r: command not found`. The repository's `.gitattributes` enforces this.

## 5. The toolchain is stated, and the shell is part of it

`curriculum/toolchain.md` lists every tool with a Windows install command. Git
for Windows (Git Bash), Node 24 and pnpm 10 are **required** — the labs cannot
run without them. Nothing in the kit needs WSL, and nothing in it needs a
Linux container.

## Running this on another machine

1. Install the toolchain — `curriculum/toolchain.md`.
2. Clone the repository anywhere you like.
3. `gh auth login`, once, as yourself.
4. `export GITHUB_USER="$(gh api user --jq .login)"`.
5. `bash curriculum/scripts/probe-capabilities.sh`.

Nothing else changes. The labs, the verification scripts and the runbooks all
read their targets from `env.sh`.
````

- [ ] **Step 2: Commit**

```bash
git add curriculum/PORTABILITY.md
git commit -m "docs: state the portability contract for forks and other machines"
```

---

## Phase 1 — Substrate: `orders-api`

### Task 1.1: Toolchain and project scaffolding

**Files:**
- Create: `package.json`
- Create: `pnpm-lock.yaml` (produced by `pnpm add`; the authoritative pin)
- Create: `tsconfig.json`
- Create: `tsconfig.build.json`
- Create: `eslint.config.js`
- Create: `.prettierrc.json`
- Create: `.prettierignore`
- Create: `vitest.config.ts`
- Create: `.npmrc`
- Create: `commitlint.config.js`
- Create: `.gitignore` entries (already in Task 0.1)

**Interfaces:**
- Consumes: nothing
- Produces: npm scripts `build`, `typecheck`, `lint`, `lint:fix`, `format`, `format:check`, `test`, `test:watch`, `test:coverage`, `verify`; a strict ESM TypeScript project rooted at `src/`

- [ ] **Step 1: Write `package.json`**

```json
{
  "name": "orders-api",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "packageManager": "pnpm@10.18.3",
  "engines": {
    "node": ">=24"
  },
  "scripts": {
    "build": "tsc -p tsconfig.build.json",
    "typecheck": "tsc --noEmit",
    "lint": "eslint .",
    "lint:fix": "eslint . --fix",
    "format": "prettier --write .",
    "format:check": "prettier --check .",
    "test": "vitest run",
    "test:watch": "vitest",
    "test:coverage": "vitest run --coverage",
    "verify": "pnpm format:check && pnpm lint && pnpm typecheck && pnpm test && pnpm test:coverage",
    "commitlint": "commitlint --edit"
  }
}
```

- [ ] **Step 2: Install the toolchain**

```bash
# Run from the repository root — the directory that holds package.json.
# From anywhere inside the clone, find it with: git rev-parse --show-toplevel
pnpm add -D typescript@^5 vitest@^3 @vitest/coverage-v8@^3 eslint@^9 @eslint/js@^9 typescript-eslint@^8 \
  prettier@^3 eslint-config-prettier@^10 @types/node@^24 \
  @commitlint/cli@^19 @commitlint/config-conventional@^19
```

> **Write `package.json` before installing anything.** `pnpm add` adds to the
> manifest it finds. Install first and then write `package.json` by hand, and
> you replace the resolved `devDependencies` with nothing — the next
> `pnpm install` then prunes the entire toolchain out of `node_modules` and out
> of the lockfile, and every later command (`pnpm typecheck`, `pnpm lint`,
> `pnpm test`) fails with "command not found".

> The `pnpm-lock.yaml` produced here is the authoritative pin. The plan deliberately specifies package *ranges* rather than exact versions, because a stale exact version in a plan goes stale the moment the registry moves. Do not hand-edit the lockfile.
>
> **One dependency is deliberately old.** `minimist@1.2.5` is pinned to a version
> with a published advisory (GHSA-xvch-5gv4-984h, prototype pollution). It is
> not used by the substrate — it exists so that Lab 11 has a Dependabot pull
> request to open, which the spec requires of the seed. Its severity is
> *moderate*, so Lab 06's `pnpm audit --audit-level=high` gate does not trip on
> it; confirm that with `pnpm audit` before Lab 06 runs.

- [ ] **Step 3: Write `tsconfig.json`**

```json
{
  "compilerOptions": {
    "target": "ES2023",
    "lib": ["ES2023"],
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "outDir": "dist",
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noImplicitOverride": true,
    "exactOptionalPropertyTypes": true,
    "noFallthroughCasesInSwitch": true,
    "verbatimModuleSyntax": true,
    "isolatedModules": true,
    "esModuleInterop": true,
    "forceConsistentCasingInFileNames": true,
    "skipLibCheck": true,
    "declaration": true,
    "sourceMap": true,
    "types": ["node"]
  },
  "include": ["src/**/*.ts", "vitest.config.ts"]
}
```

> `rootDir` is deliberately **absent** here: `vitest.config.ts` lives outside `src/`, and a `rootDir` narrower than the include set makes `tsc` error with *"is not under rootDir"*. The build config below narrows it instead.

- [ ] **Step 4: Write `tsconfig.build.json`**

```json
{
  "extends": "./tsconfig.json",
  "compilerOptions": {
    "rootDir": "src"
  },
  "include": ["src/**/*.ts"],
  "exclude": ["src/**/*.test.ts"]
}
```

- [ ] **Step 5: Write `vitest.config.ts`**

```ts
import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'node',
    include: ['src/**/*.test.ts'],
    coverage: {
      provider: 'v8',
      reporter: ['text', 'lcov'],
      include: ['src/**/*.ts'],
      exclude: ['src/**/*.test.ts', 'src/index.ts'],
      thresholds: {
        lines: 80,
        functions: 80,
        branches: 75,
        statements: 80,
      },
    },
  },
});
```

- [ ] **Step 6: Write `eslint.config.js`**

```js
import js from '@eslint/js';
import tseslint from 'typescript-eslint';
import prettier from 'eslint-config-prettier';

export default tseslint.config(
  { ignores: ['dist/**', 'coverage/**', 'node_modules/**', 'curriculum/**'] },
  js.configs.recommended,
  ...tseslint.configs.recommendedTypeChecked,
  {
    languageOptions: {
      parserOptions: {
        projectService: {
          // These two root-level JS config files are not in a tsconfig; without
          // this, the type-aware rules fail with "file was not found by the
          // project service".
          allowDefaultProject: ['eslint.config.js', 'commitlint.config.js'],
        },
        tsconfigRootDir: import.meta.dirname,
      },
    },
    rules: {
      '@typescript-eslint/no-explicit-any': 'error',
      '@typescript-eslint/no-floating-promises': 'error',
      '@typescript-eslint/consistent-type-imports': 'error',
      '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
      'no-console': 'error',
    },
  },
  prettier,
);
```

> `no-console: 'error'` is deliberate: Lab 11's Semgrep exercise needs a rule the native scanners do not cover, and this is the seed for it. The seed is the console write in `src/application/exportReport.ts` — silenced with an eslint disable comment, which semgrep does not honour, so the scanner still finds it.

- [ ] **Step 7: Write `.prettierrc.json`, `.prettierignore`, `.npmrc`, `commitlint.config.js`**

`.prettierrc.json`:
```json
{
  "semi": true,
  "singleQuote": true,
  "trailingComma": "all",
  "printWidth": 100,
  "tabWidth": 2,
  "arrowParens": "always"
}
```

`.prettierignore`:
```
dist
coverage
node_modules
pnpm-lock.yaml
curriculum/specs
curriculum/plans
.superpowers
```

> `curriculum/plans` is here because the plan is a tracked document: without
> it, `pnpm format:check` checks the plan itself, the baseline CI is red on
> the very first push, and `pnpm format` rewrites a 4 900-line file whose
> "Source: … plan lines N–M" citations every other task quotes.

`.npmrc`:
```
engine-strict=true
```

`commitlint.config.js`:
```js
export default {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'body-max-line-length': [0, 'always'],
    'type-enum': [
      2,
      'always',
      [
        'feat',
        'fix',
        'refs',
        'docs',
        'test',
        'chore',
        'perf',
        'ci',
      ],
    ],
  },
};
```

- [ ] **Step 8: Verify the toolchain runs**

Run:
```bash
pnpm install
pnpm typecheck
pnpm lint
pnpm format:check
```
Expected: `typecheck` reports no errors (there is no source yet), `lint` passes, `format:check` may report the files just written as unformatted — run `pnpm format` once, then `pnpm format:check` must pass.

- [ ] **Step 9: Commit**

```bash
git add package.json pnpm-lock.yaml tsconfig.json tsconfig.build.json \
  eslint.config.js .prettierrc.json .prettierignore vitest.config.ts .npmrc commitlint.config.js
git commit -m "chore: scaffold TypeScript toolchain for orders-api"
```

---

### Task 1.2: Domain layer (TDD)

**Files:**
- Create: `src/domain/order.ts`
- Create: `src/domain/tax.ts`
- Create: `src/domain/discount.ts`
- Create: `src/domain/pricing.ts`
- Create: `src/domain/order.test.ts`
- Create: `src/domain/tax.test.ts`
- Create: `src/domain/discount.test.ts`
- Create: `src/domain/pricing.test.ts`

**Interfaces:**
- Consumes: nothing
- Produces:
  - `order.ts`: `interface OrderLine { sku: string; quantity: number; unitPriceCents: number }`, `interface Order { id: string; customerId: string; region: string; lines: OrderLine[]; placedAt: string }`, `function createOrder(id, customerId, region, lines, now?): Order`
  - `tax.ts`: `function taxRateBps(region: string): number`, `function taxCents(subtotalCents: number, region: string): number`
  - `discount.ts`: `interface DiscountRule { code: string; percentBps: number; minSubtotalCents: number }`, `const DISCOUNTS: DiscountRule[]`, `function discountCents(subtotalCents: number, code?: string): number`
  - `pricing.ts`: `interface PriceBreakdown { subtotalCents; discountCents; taxableCents; taxCents; totalCents }` (all `number`), `function priceSubtotal(lines): number`, `function priceOrder(lines, region, discountCode?): PriceBreakdown`

- [ ] **Step 1: Write the failing tests**

`src/domain/tax.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { taxCents, taxRateBps } from './tax.js';

describe('tax', () => {
  it('exposes the rate in basis points', () => {
    expect(taxRateBps('US-CA')).toBe(725);
    expect(taxRateBps('GB')).toBe(2000);
  });

  it('rejects an unknown region', () => {
    expect(() => taxRateBps('MARS')).toThrow('unknown region: MARS');
  });

  it('computes tax in cents, rounded to the nearest cent', () => {
    expect(taxCents(10_000, 'US-CA')).toBe(725);
    expect(taxCents(999, 'US-CA')).toBe(72);
  });
});
```

`src/domain/discount.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { discountCents } from './discount.js';

describe('discount', () => {
  it('returns zero when no code is supplied', () => {
    expect(discountCents(100_000)).toBe(0);
  });

  it('rejects an unknown code', () => {
    expect(() => discountCents(100_000, 'NOPE')).toThrow('unknown discount code: NOPE');
  });

  it('ignores a code whose minimum subtotal is not met', () => {
    expect(discountCents(100, 'WELCOME10')).toBe(0);
  });

  it('applies the percentage once the minimum is met', () => {
    expect(discountCents(50_000, 'WELCOME10')).toBe(5_000);
    expect(discountCents(200_000, 'BULK15')).toBe(30_000);
  });
});
```

`src/domain/order.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { createOrder } from './order.js';

describe('createOrder', () => {
  const line = { sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 };

  it('builds an order with an ISO timestamp', () => {
    const order = createOrder('o-1', 'c-1', 'US-CA', [line], new Date('2026-01-02T03:04:05Z'));
    expect(order.id).toBe('o-1');
    expect(order.placedAt).toBe('2026-01-02T03:04:05.000Z');
    expect(order.lines).toHaveLength(1);
  });

  it('rejects an order with no lines', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [])).toThrow('at least one line');
  });

  it('rejects a non-positive quantity', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [{ ...line, quantity: 0 }])).toThrow(
      'invalid quantity for SKU-1',
    );
  });

  it('rejects a negative unit price', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [{ ...line, unitPriceCents: -1 }])).toThrow(
      'invalid unit price for SKU-1',
    );
  });
});
```

`src/domain/pricing.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { priceOrder, priceSubtotal } from './pricing.js';

const lines = [
  { quantity: 2, unitPriceCents: 1_500 },
  { quantity: 1, unitPriceCents: 500 },
];

describe('pricing', () => {
  it('sums the subtotal', () => {
    expect(priceSubtotal(lines)).toBe(3_500);
  });

  it('produces a full breakdown', () => {
    expect(priceOrder(lines, 'US-CA')).toEqual({
      subtotalCents: 3_500,
      discountCents: 0,
      taxableCents: 3_500,
      taxCents: 254,
      totalCents: 3_754,
    });
  });

  it('applies a discount before tax', () => {
    const breakdown = priceOrder([{ quantity: 1, unitPriceCents: 50_000 }], 'US-CA', 'WELCOME10');
    expect(breakdown.discountCents).toBe(5_000);
    expect(breakdown.taxableCents).toBe(45_000);
    expect(breakdown.taxCents).toBe(3_263);
  });
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `pnpm test`
Expected: FAIL with `Failed to resolve import "./tax.js"` (or equivalent) for each suite. The `.js` extension in the import specifier is required because `moduleResolution` is `NodeNext` — TypeScript resolves `./tax.js` to `./tax.ts` on disk but emits the correct runtime specifier.

- [ ] **Step 3: Write the implementations**

`src/domain/order.ts`:
```ts
export interface OrderLine {
  sku: string;
  quantity: number;
  unitPriceCents: number;
}

export interface Order {
  id: string;
  customerId: string;
  region: string;
  lines: OrderLine[];
  placedAt: string;
}

export function createOrder(
  id: string,
  customerId: string,
  region: string,
  lines: OrderLine[],
  now: Date = new Date(),
): Order {
  if (lines.length === 0) {
    throw new Error(`order ${id} must have at least one line`);
  }
  for (const line of lines) {
    if (line.quantity <= 0) {
      throw new Error(`invalid quantity for ${line.sku}`);
    }
    if (line.unitPriceCents < 0) {
      throw new Error(`invalid unit price for ${line.sku}`);
    }
  }
  return { id, customerId, region, lines, placedAt: now.toISOString() };
}
```

`src/domain/tax.ts`:
```ts
const TAX_RATES_BPS: Record<string, number> = {
  'US-CA': 725,
  'US-NY': 400,
  'US-TX': 625,
  GB: 2_000,
  DE: 1_900,
};

export function taxRateBps(region: string): number {
  const rate = TAX_RATES_BPS[region];
  if (rate === undefined) {
    throw new Error(`unknown region: ${region}`);
  }
  return rate;
}

export function taxCents(subtotalCents: number, region: string): number {
  return Math.round((subtotalCents * taxRateBps(region)) / 10_000);
}
```

`src/domain/discount.ts`:
```ts
export interface DiscountRule {
  code: string;
  percentBps: number;
  minSubtotalCents: number;
}

export const DISCOUNTS: DiscountRule[] = [
  { code: 'WELCOME10', percentBps: 1_000, minSubtotalCents: 5_000 },
  { code: 'BULK15', percentBps: 1_500, minSubtotalCents: 100_000 },
];

export function discountCents(subtotalCents: number, code?: string): number {
  if (code === undefined) {
    return 0;
  }
  const rule = DISCOUNTS.find((r) => r.code === code);
  if (rule === undefined) {
    throw new Error(`unknown discount code: ${code}`);
  }
  if (subtotalCents < rule.minSubtotalCents) {
    return 0;
  }
  return Math.round((subtotalCents * rule.percentBps) / 10_000);
}
```

`src/domain/pricing.ts`:
```ts
import { discountCents } from './discount.js';
import { taxCents } from './tax.js';

export interface PriceBreakdown {
  subtotalCents: number;
  discountCents: number;
  taxableCents: number;
  taxCents: number;
  totalCents: number;
}

export type PriceableLine = { quantity: number; unitPriceCents: number };

export function priceSubtotal(lines: PriceableLine[]): number {
  return lines.reduce((sum, line) => sum + line.quantity * line.unitPriceCents, 0);
}

export function priceOrder(
  lines: PriceableLine[],
  region: string,
  discountCode?: string,
): PriceBreakdown {
  const subtotalCents = priceSubtotal(lines);
  const discount = discountCents(subtotalCents, discountCode);
  const taxableCents = subtotalCents - discount;
  const tax = taxCents(taxableCents, region);
  return {
    subtotalCents,
    discountCents: discount,
    taxableCents,
    taxCents: tax,
    totalCents: taxableCents + tax,
  };
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `pnpm test`
Expected: PASS — 4 suites, 14 tests, 0 failures. Then `pnpm typecheck` and `pnpm lint` must also pass.

- [ ] **Step 5: Commit**

```bash
git add src/domain
git commit -m "feat: add orders domain layer with tax, discount and pricing rules"
```

---

### Task 1.3: Application layer — including the planted CSV-injection flaw

**Files:**
- Create: `src/infra/orderRepository.ts`
- Create: `src/infra/inMemoryOrderRepository.ts`
- Create: `src/application/placeOrder.ts`
- Create: `src/application/exportReport.ts`
- Create: "src/application/placeOrder.test.ts"
- Create: `src/application/exportReport.test.ts`

**Interfaces:**
- Consumes: `Order`, `OrderLine`, `createOrder` from `src/domain/order.ts`; `PriceBreakdown`, `priceOrder` from `src/domain/pricing.ts`
- Produces:
  - `src/infra/orderRepository.ts` and `src/infra/inMemoryOrderRepository.ts` — **this task owns both files**, because `placeOrder.test.ts` imports the class. There is exactly one order in which the phase can be built.
  - `placeOrder.ts`: `interface PlaceOrderCommand { id; customerId; region; lines: OrderLine[]; discountCode?: string }`, `interface PlaceOrderResult { order: Order; pricing: PriceBreakdown }`, `function placeOrder(cmd, repo, now?): PlaceOrderResult`
  - `exportReport.ts`: `function toCsv(orders: Order[]): string` — **deliberately unquoted**, see below

- [ ] **Step 1: Write the failing tests**

`src/application/placeOrder.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { placeOrder } from './placeOrder.js';
import { InMemoryOrderRepository } from '../infra/inMemoryOrderRepository.js';

describe('placeOrder', () => {
  it('saves the order and returns its pricing', () => {
    const repo = new InMemoryOrderRepository();
    const result = placeOrder(
      {
        id: 'o-1',
        customerId: 'c-1',
        region: 'US-CA',
        lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
      },
      repo,
      new Date('2026-01-02T03:04:05Z'),
    );

    expect(result.pricing.totalCents).toBe(3_218);
    expect(repo.findById('o-1')).toEqual(result.order);
  });

  it('does not persist an order that fails validation', () => {
    const repo = new InMemoryOrderRepository();
    expect(() =>
      placeOrder({ id: 'o-2', customerId: 'c-1', region: 'US-CA', lines: [] }, repo),
    ).toThrow('at least one line');
    expect(repo.all()).toHaveLength(0);
  });
});
```

`src/application/exportReport.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { toCsv } from './exportReport.js';
import type { Order } from '../domain/order.js';

const order = (customerId: string): Order => ({
  id: 'o-1',
  customerId,
  region: 'US-CA',
  placedAt: '2026-01-02T03:04:05.000Z',
  lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
});

describe('toCsv', () => {
  it('emits a header and one row per order line', () => {
    const csv = toCsv([order('c-1')]);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv.split('\n')[0]).toBe('order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents');
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits an empty report for no orders', () => {
    expect(toCsv([])).toBe('order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents');
  });
});
```

> Note what is **not** tested: a `customerId` containing a comma or a leading `=`. That gap is the planted flaw, and Lab 11 is where it is found and closed. A test that asserts the current unsafe behaviour would block the fix; a test that asserts the safe behaviour would fail now. Leaving it untested is the point.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `pnpm test`
Expected: FAIL — `Failed to resolve url ./placeOrder.js (resolved id: ./placeOrder.js)`
and the same for `./exportReport.js` (or equivalent — the wording varies by
Vitest version). Note that the **first** unresolved import is usually
`../infra/inMemoryOrderRepository.js`, not `./placeOrder.js`, because the
repository port is created in Step 3 and the application layer imports it.

- [ ] **Step 3: Write the repository port and its in-memory implementation**

`src/infra/orderRepository.ts`:
```ts
import type { Order } from '../domain/order.js';

export interface OrderRepository {
  save(order: Order): void;
  findById(id: string): Order | undefined;
  all(): Order[];
}
```

`src/infra/inMemoryOrderRepository.ts`:
```ts
import type { Order } from '../domain/order.js';
import type { OrderRepository } from './orderRepository.js';

export class InMemoryOrderRepository implements OrderRepository {
  private readonly orders = new Map<string, Order>();

  save(order: Order): void {
    this.orders.set(order.id, order);
  }

  findById(id: string): Order | undefined {
    return this.orders.get(id);
  }

  all(): Order[] {
    return [...this.orders.values()];
  }
}
```


> These two files come first, before the application layer, because
> `placeOrder.test.ts` imports `InMemoryOrderRepository`. Task 1.4 owns only
> `logger.ts`, `config.ts` and `index.ts`.

- [ ] **Step 4: Write the implementations**

`src/application/placeOrder.ts`:
```ts
import { createOrder, type Order, type OrderLine } from '../domain/order.js';
import { priceOrder, type PriceBreakdown } from '../domain/pricing.js';
import type { OrderRepository } from '../infra/orderRepository.js';

export interface PlaceOrderCommand {
  id: string;
  customerId: string;
  region: string;
  lines: OrderLine[];
  discountCode?: string;
}

export interface PlaceOrderResult {
  order: Order;
  pricing: PriceBreakdown;
}

export function placeOrder(
  cmd: PlaceOrderCommand,
  repo: OrderRepository,
  now: Date = new Date(),
): PlaceOrderResult {
  const order = createOrder(cmd.id, cmd.customerId, cmd.region, cmd.lines, now);
  const pricing = priceOrder(order.lines, order.region, cmd.discountCode);
  repo.save(order);
  return { order, pricing };
}
```

`src/application/exportReport.ts`:
```ts
import type { Order } from '../domain/order.js';

const COLUMNS = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

export function toCsv(orders: Order[]): string {
  // Deliberate. A naive export announces itself on the console. ESLint's
  // no-console rule is silenced with the disable comment below - and semgrep
  // does not honour eslint disable comments, so the scanner still finds it.
  // That is the lesson Lab 11 is built on.
  // eslint-disable-next-line no-console
  console.log(`exporting ${orders.length} order(s)`);
  const rows: string[] = [];
  for (const order of orders) {
    for (const line of order.lines) {
      rows.push(
        [
          order.id,
          order.customerId,
          order.region,
          order.placedAt,
          line.sku,
          String(line.quantity),
          String(line.unitPriceCents),
        ].join(','),
      );
    }
  }
  return [COLUMNS, ...rows].join('\n');
}
```

> **This is the planted flaw.** No cell is quoted or escaped, and no cell is neutralised against spreadsheet formula injection. A `customerId` of `Acme, Inc.` corrupts the row; a `customerId` of `=cmd|'/c calc'!A1` executes when the file is opened in Excel or Google Sheets. Lab 11 closes this. Do not "fix it while you're in here" — a curriculum with nothing left to find teaches nothing.
>
> **And a second one, for Lab 11's scanner:** the export logs to the console.
> ESLint's `no-console: 'error'` rule is silenced with a disable comment —
> and semgrep does not honour eslint disable comments, so the scanner still
> finds it. Do not remove the console write either.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `pnpm test`
Expected: PASS — 6 suites, 18 tests, 0 failures.

- [ ] **Step 6: Commit**

```bash
git add src/application src/infra
git commit -m "feat: add placeOrder use case and CSV report export" \
  -m "Two defects are planted here on purpose. toCsv does not quote or escape
cells, so a customerId of 'Acme, Inc.' corrupts the row and one of
'=cmd|...!A1' executes when the file is opened in a spreadsheet. And the
export logs its header to the console, which the no-console rule silences
with a disable comment - semgrep does not honour that comment, which is
what Lab 11 finds. Do not fix either here: Lab 11 is where they close."
```

---

### Task 1.4: Infrastructure layer

**Files:**
- Create: `src/infra/logger.ts`
- Create: `src/infra/config.ts`
- Create: `src/infra/logger.test.ts`
- Create: `src/infra/config.test.ts`
- Create: `src/index.ts`

**Interfaces:**
- Consumes: `Order` from `src/domain/order.ts`
- Produces:
  - `orderRepository.ts`: `interface OrderRepository { save(order: Order): void; findById(id: string): Order | undefined; all(): Order[] }`
  - `inMemoryOrderRepository.ts`: `class InMemoryOrderRepository implements OrderRepository`
  - `logger.ts`: `type LogLevel = 'debug' | 'info' | 'warn' | 'error'`, `interface Logger { debug(m: string): void; info(m: string): void; warn(m: string): void; error(m: string): void }`, `function createLogger(min?: LogLevel, sink?: (line: string) => void): Logger`
  - `config.ts`: `interface AppConfig { logLevel: LogLevel }`, `function loadConfig(env?: NodeJS.ProcessEnv): AppConfig` — it carries only what the application actually reads; an unread setting is a liability in a service whose job is to look plausible
  - `index.ts`: barrel re-exporting the public surface

- [ ] **Step 1: Write the failing tests**

`src/infra/logger.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { createLogger } from './logger.js';

describe('createLogger', () => {
  it('suppresses messages below the minimum level', () => {
    const lines: string[] = [];
    const log = createLogger('warn', (l) => lines.push(l));
    log.debug('d');
    log.info('i');
    log.warn('w');
    log.error('e');
    expect(lines).toEqual(['[WARN] w', '[ERROR] e']);
  });

  it('defaults to info', () => {
    const lines: string[] = [];
    createLogger(undefined, (l) => lines.push(l)).info('hello');
    expect(lines).toEqual(['[INFO] hello']);
  });
});
```

`src/infra/config.test.ts`:
```ts
import { describe, expect, it } from 'vitest';
import { loadConfig } from './config.js';

describe('loadConfig', () => {
  it('applies defaults when nothing is set', () => {
    expect(loadConfig({})).toEqual({ logLevel: 'info' });
  });

  it('reads overrides from the environment', () => {
    expect(loadConfig({ LOG_LEVEL: 'debug' })).toEqual({ logLevel: 'debug' });
  });
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `pnpm test`
Expected: FAIL — unresolved imports `./logger.js` and `./config.js`.

- [ ] **Step 3: Write the implementations**

`src/infra/logger.ts`:
```ts
export type LogLevel = 'debug' | 'info' | 'warn' | 'error';

const SEVERITY: Record<LogLevel, number> = { debug: 10, info: 20, warn: 30, error: 40 };

export interface Logger {
  debug(message: string): void;
  info(message: string): void;
  warn(message: string): void;
  error(message: string): void;
}

export function createLogger(
  min: LogLevel = 'info',
  // eslint-disable-next-line no-console
  sink: (line: string) => void = console.log,
): Logger {
  const emit =
    (level: LogLevel) =>
    (message: string): void => {
      if (SEVERITY[level] >= SEVERITY[min]) {
        sink(`[${level.toUpperCase()}] ${message}`);
      }
    };
  return {
    debug: emit('debug'),
    info: emit('info'),
    warn: emit('warn'),
    error: emit('error'),
  };
}
```

`src/infra/config.ts`:
```ts
import type { LogLevel } from './logger.js';

export interface AppConfig {
  logLevel: LogLevel;
}

const LOG_LEVELS: LogLevel[] = ['debug', 'info', 'warn', 'error'];

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const requested = env.LOG_LEVEL;
  const logLevel = LOG_LEVELS.includes(requested as LogLevel)
    ? (requested as LogLevel)
    : 'info';
  return { logLevel };
}
```

`src/index.ts`:
```ts
export * from './domain/order.js';
export * from './domain/tax.js';
export * from './domain/discount.js';
export * from './domain/pricing.js';
export * from './application/placeOrder.js';
export * from './application/exportReport.js';
export * from './infra/orderRepository.js';
export * from './infra/inMemoryOrderRepository.js';
export * from './infra/logger.js';
export * from './infra/config.js';
```

- [ ] **Step 4: Run the full verification**

Run: `pnpm verify`
Expected: `format:check`, `lint`, `typecheck` all pass; `test` reports 8 suites / 22 tests, 0 failures; `test:coverage` meets the thresholds above.

- [ ] **Step 5: Commit**

```bash
git add src
git commit -m "feat: add repository, logger and config infrastructure"
```

---

## Phase 2 — Platform skeleton

### Task 2.1: Product README and the `docs/` tree

**Files:**
- Create: `README.md`
- Create: `docs/README.md`
- Create: `docs/adr/README.md`
- Create: `docs/api/README.md`
- Create: `docs/runbooks/README.md`
- Create: `docs/onboarding/README.md`
- Create: `curriculum/scripts/check-docs.sh`

**Interfaces:**
- Consumes: nothing
- Produces: the `docs/` tree and `check-docs.sh`, which validates the provenance-footer convention (Global Constraint 4)

- [ ] **Step 1: Write `README.md` (the product README)**

````markdown
# orders-api

Order management API for Northwind Trading. Handles order capture, pricing
(subtotal, discount, tax) and CSV report export.

## Getting started

```bash
pnpm install
pnpm verify
```

## Layout

| Path | Purpose |
|---|---|
| `src/domain/` | Pure business rules — order shape, tax table, discounts, pricing. No I/O. |
| `src/application/` | Use cases. `placeOrder`, `exportReport`. |
| `src/infra/` | Adapters — repository interface and in-memory implementation, logger, config. |
| `docs/` | Documentation produced by working on this service. |
| `curriculum/` | The training overlay. Not part of the product. |

## Commands

| Command | Purpose |
|---|---|
| `pnpm build` | Compile to `dist/`. |
| `pnpm typecheck` | Type-check without emitting. |
| `pnpm lint` | ESLint, type-aware. |
| `pnpm format:check` | Prettier check. |
| `pnpm test` | Vitest. |
| `pnpm test:coverage` | Vitest with coverage thresholds enforced. |
| `pnpm verify` | Everything above, in the order CI runs it. |

## Status

Under active development. See `docs/` for the current state of play.
````

- [ ] **Step 2: Write the four `docs/` README files**

`docs/README.md`:
````markdown
# Documentation

Everything in this directory is an artifact **produced by doing the work** on
`orders-api`. If a document explains an exercise or the GitHub platform, it
belongs in `curriculum/` instead.

| Directory | Contains | Produced in |
|---|---|---|
| `adr/` | Architecture decision records | Lab 02, Lab 12 |
| `api/` | API reference | Lab 01, Lab 10 |
| `runbooks/` | Operational runbooks | Lab 04, Lab 05, Lab 06, Lab 07, Lab 08, Lab 09, Lab 11, Lab 12 |
| `onboarding/` | Guides for new team members | Lab 00 |

## Provenance

Every file here ends with a provenance footer — an HTML comment naming the lab
that produced the file, for example
`<!-- produced-by: Lab 05 — branch-rules -->`.

`curriculum/scripts/check-docs.sh` verifies that footer is present on every file
and that the referenced lab exists. Run it before you open a PR.

<!-- produced-by: Lab 00 — setup -->
````

`docs/adr/README.md`:
````markdown
# Architecture decision records

One file per decision, numbered, never edited after acceptance — a superseded
decision gets a new ADR that references the old one.

## Template

```markdown
# ADR NNNN — <title>

- **Status:** Accepted
- **Date:** YYYY-MM-DD
- **Lab:** Lab NN

## Context

What was true at the time. The forces, the constraints, the thing that made a
decision necessary.

## Decision

What was decided, stated in the active voice.

## Consequences

What this makes easy, what it makes hard, and what you now have to remember.

## Alternatives considered

What else was on the table, and why it was not chosen.
```

## Index

| ADR | Title | Status | Date |
|---|---|---|---|

<!-- produced-by: Lab 00 — setup -->
````

`docs/api/README.md`:
```markdown
# API reference

One file per endpoint. Written when the endpoint ships, not before.

| Endpoint | Status | Document |
|---|---|---|
| `GET /orders` | Planned — no HTTP server exists yet | — |
| `POST /orders` | Planned — no HTTP server exists yet | — |
| `GET /orders/export.csv` | In progress (Lab 01) | `orders-export.md` |

> **There is no HTTP server in this repository.** The substrate is a domain and
> application layer with no transport, so the two endpoints above are a *plan*,
> not a shipped surface. They are listed so the shape of the API is on record
> for Lab 01 to extend — not because they answer requests.

Two documents are added by the labs:

| Document | Produced in |
|---|---|
| `orders-export.md` | Lab 01 |
| `shared-tax-table.md` | Lab 10 |

<!-- produced-by: Lab 00 — setup -->
```

`docs/runbooks/README.md`:
```markdown
# Runbooks

What to do when something is on fire, or when a policy needs explaining.

| Runbook | Covers | Produced in |
|---|---|---|
| `branch-policy.md` | Why you cannot push to `main` | Lab 05 |
| `release.md` | Cutting and shipping a release | Lab 08 |
| `hotfix.md` | Emergency changes | Lab 09 |
| `rollback.md` | Undoing a bad release | Lab 09 |
| `flaky-test-triage.md` | A CI check that fails intermittently | Lab 06 |
| `security-incident.md` | A credential leaked | Lab 11 |
| `offboarding.md` | Someone is leaving | Lab 12 |
| `review-policy.md` | What "approved" means here | Lab 04 |
| `code-ownership.md` | Who owns which path, and why | Lab 07 |
| `governance-summary.md` | The audit trail, summarised | Lab 12 |

<!-- produced-by: Lab 00 — setup -->
```

`docs/onboarding/README.md`:
```markdown
# Onboarding

Everything a new engineer needs in their first week, written by someone who
just went through it.

| Guide | Produced in |
|---|---|
| `01-first-week.md` | Lab 00 |

<!-- produced-by: Lab 00 — setup -->
```

- [ ] **Step 3: Create `curriculum/scripts/check-docs.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Verifies that every file under docs/ carries a provenance footer naming a
# real lab. Exits non-zero if any file is missing one.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
DOCS_DIR="${REPO_ROOT}/docs"
LABS_DIR="${REPO_ROOT}/curriculum/labs"

fail=0
checked=0

while IFS= read -r file; do
  checked=$((checked + 1))
  # -m1 takes the FIRST matching footer only. A document may also show the
  # footer as an example; matching several lines would splice several lab
  # numbers into one and make the lab lookup below meaningless.
  if ! footer="$(grep -m1 -E '^<!-- produced-by: Lab [0-9]{2} — [a-z0-9-]+ -->$' "$file")"; then
    printf 'MISSING FOOTER  %s\n' "${file#"${REPO_ROOT}/"}"
    fail=$((fail + 1))
    continue
  fi
  lab_num="$(printf '%s' "$footer" | sed -n -E 's/^<!-- produced-by: Lab ([0-9]{2}) .*/\1/p' | head -n 1)"
  # The labs directory does not exist until Phase 4; skip the existence check
  # until then rather than failing the whole check on an empty tree.
  if [ -d "$LABS_DIR" ]; then
    if ! ls -d "${LABS_DIR}/${lab_num}-"* >/dev/null 2>&1; then
      printf 'UNKNOWN LAB     %s (references Lab %s)\n' "${file#"${REPO_ROOT}/"}" "$lab_num"
      fail=$((fail + 1))
      continue
    fi
  fi
done < <(find "$DOCS_DIR" -type f -name '*.md' | sort)

printf '\nchecked %d file(s), %d problem(s)\n' "$checked" "$fail"
[[ $fail -eq 0 ]]
```

- [ ] **Step 4: Run the check**

Run: `bash curriculum/scripts/check-docs.sh`
Expected: `checked 5 file(s), 0 problem(s)` and exit code 0.

- [ ] **Step 5: Commit**

```bash
git add README.md docs curriculum/scripts/check-docs.sh
git commit -m "docs: add product readme, docs tree and provenance checker"
```

---

### Task 2.2: GitHub templates and a minimal CI workflow

**Files:**
- Create: `.github/ISSUE_TEMPLATE/bug_report.yml`
- Create: `.github/ISSUE_TEMPLATE/feature_request.yml`
- Create: `.github/ISSUE_TEMPLATE/config.yml`
- Create: `.github/PULL_REQUEST_TEMPLATE.md`
- Create: `.github/workflows/ci.yml`
- Create: `.github/dependabot.yml`
- Create: `.github/workflows/pr-title.yml`

**Interfaces:**
- Consumes: `pnpm` scripts from Task 1.1
- Produces: issue forms, a PR template, a `pr-title` job name that the Lab 05 ruleset can require as a status check

- [ ] **Step 1: Write `.github/ISSUE_TEMPLATE/bug_report.yml`**

```yaml
name: Bug report
description: Something behaves differently from what it should
title: '[Bug]: '
labels: ['bug', 'needs-triage']
body:
  - type: markdown
    attributes:
      value: |
        Thanks for the report. The more precisely the behaviour is described,
        the faster it can be reproduced and fixed.
  - type: input
    id: component
    attributes:
      label: Component
      description: Which part of orders-api is affected?
      placeholder: pricing, exportReport, config
    validations:
      required: true
  - type: textarea
    id: repro
    attributes:
      label: Steps to reproduce
      description: The exact commands or clicks that show the problem.
      placeholder: |
        1. Place an order for customer 'c-1' in region US-CA
        2. Run `pnpm test`
        3. Observe ...
    validations:
      required: true
  - type: textarea
    id: expected
    attributes:
      label: Expected behaviour
    validations:
      required: true
  - type: textarea
    id: actual
    attributes:
      label: Actual behaviour
    validations:
      required: true
  - type: input
    id: severity
    attributes:
      label: Severity
      description: P1 blocks a release, P2 degrades it, P3 is cosmetic.
      placeholder: P2
    validations:
      required: true
```

- [ ] **Step 2: Write `.github/ISSUE_TEMPLATE/feature_request.yml`**

```yaml
name: Feature request
description: Something the service should be able to do
title: '[Feature]: '
labels: ['enhancement', 'needs-triage']
body:
  - type: markdown
    attributes:
      value: |
        A feature request becomes work only once it is specific. "Add export"
        is a discussion; "export orders as CSV, filtered by date range" is a
        task. If yours is not specific yet, open a Discussion first.
  - type: textarea
    id: problem
    attributes:
      label: What problem does this solve?
      description: Describe the need, not the solution.
    validations:
      required: true
  - type: textarea
    id: proposal
    attributes:
      label: Proposed behaviour
      description: What should the service do, concretely?
    validations:
      required: true
  - type: textarea
    id: acceptance
    attributes:
      label: Acceptance criteria
      description: How will we know it is done?
      placeholder: |
        - Given an order list, the response is CSV with a header row
        - Given a date range, only orders in that range are included
    validations:
      required: true
  - type: textarea
    id: alternatives
    attributes:
      label: Alternatives considered
```

- [ ] **Step 3: Write `.github/ISSUE_TEMPLATE/config.yml`**

```yaml
blank_issues_enabled: false
contact_links:
  - name: Architecture question
    url: https://github.com/{{ORG_LOGIN}}/xghcollab/discussions
    about: Ask before building — architectural questions belong in Discussions.
  - name: Security issue
    url: https://github.com/{{ORG_LOGIN}}/xghcollab/security/advisories/new
    about: Report a vulnerability privately rather than in a public issue.
```

- [ ] **Step 4: Write `.github/PULL_REQUEST_TEMPLATE.md`**

```markdown
## What

<!-- One or two sentences. What does this PR change, and why? -->

## Linked issue

<!-- Closes #123 — the issue this PR delivers. -->

## How it was verified

<!-- How did you check it? Tests, manual steps, screenshots. -->

## Checklist

- [ ] `pnpm verify` passes locally
- [ ] Tests added or updated for the changed behaviour
- [ ] Documentation updated under `docs/` (with a `produced-by` footer)
- [ ] Conventional Commit messages
- [ ] PR title starts with `[Lab NN]` - the `pr-title` workflow fails the PR otherwise
```

- [ ] **Step 5: Write `.github/workflows/ci.yml`**

```yaml
name: CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true

jobs:
  verify:
    name: verify
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # No `with: version:` here. The action reads the version from the
      # packageManager field in package.json, and it throws "Multiple versions
      # of pnpm specified" when the two disagree - which would fail every
      # push and every pull request before a single step ran.
      - uses: pnpm/action-setup@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 24
          cache: pnpm
      - run: pnpm install --frozen-lockfile
      - run: pnpm format:check
      - run: pnpm lint
      - run: pnpm typecheck
      - run: pnpm test
```

> **Deliberately minimal.** This is the *baseline* CI that exists before Lab 06 upgrades it into the full enterprise pipeline (matrix, coverage, audit, secret scan, SBOM). Labs 01–05 therefore run against a real but simple gate, which is exactly the world most teams actually live in.

- [ ] **Step 6: Write `.github/workflows/pr-title.yml`**

```yaml
name: PR title

on:
  pull_request:
    # `synchronize` is load-bearing. Without it this job never runs
    # again after a push, so the `pr-title` status check is never reported for
    # the new head SHA - and Lab 05 requires that check, so every pull request
    # would sit at "Expected - Waiting for status to be reported" forever.
    types: [opened, edited, reopened, synchronize]

permissions:
  pull-requests: read

jobs:
  pr-title:
    name: pr-title
    runs-on: ubuntu-latest
    steps:
      - name: Check the PR title follows the lab convention
        uses: actions/github-script@v7
        with:
          script: |
            const title = context.payload.pull_request.title;
            const ok = /^\[Lab \d{2}\] .+/.test(title);
            if (!ok) {
              core.setFailed(`PR title must look like "[Lab 03] ...", got: ${title}`);
            }
```

- [ ] **Step 7: Write `.github/dependabot.yml`**

```yaml
version: 2
updates:
  - package-ecosystem: npm
    directory: /
    schedule:
      interval: weekly
    open-pull-requests-limit: 5
    groups:
      dev-dependencies:
        dependency-type: development
        patterns: ['*']
        update-types: ['minor', 'patch']
```

- [ ] **Step 8: Verify the workflows parse**

Run:
```bash
actionlint
```
Expected: no output.

> `actionlint` is **not** something you can run with `pnpm dlx`. The npm
> package of that name is an unmaintained wasm build with no `bin` field, so
> `pnpm dlx actionlint` fails with "No binaries found". Install the real one —
> `go install github.com/rhysd/actionlint/cmd/actionlint@latest`, the same
> command the toolchain table gives — or run it in Docker:
> `docker run --rm -v "$PWD:/repo" rhysd/actionlint:latest`.

- [ ] **Step 9: Commit**

```bash
git add .github
git commit -m "ci: add issue forms, PR template and baseline CI workflow"
```

---

### Task 2.3: Devcontainer and the setup runbook

**Files:**
- Create: `.devcontainer/devcontainer.json`
- Create: `.devcontainer/post-create.sh`
- Create: `curriculum/setup.md`

**Interfaces:**
- Consumes: `pnpm` toolchain from Task 1.1
- Produces: `curriculum/setup.md` — the single runbook that provisions the environment and is referenced by Lab 00

- [ ] **Step 1: Create `.devcontainer/devcontainer.json`**

```json
{
  "name": "orders-api",
  "image": "mcr.microsoft.com/devcontainers/typescript-node:24",
  "features": {
    "ghcr.io/devcontainers/features/github-cli:1": {},
    "ghcr.io/devcontainers/features/docker-in-docker:2": {}
  },
  "postCreateCommand": "bash .devcontainer/post-create.sh",
  "customizations": {
    "vscode": {
      "extensions": [
        "dbaeumer.vscode-eslint",
        "esbenp.prettier-vscode",
        "vitest.explorer"
      ]
    }
  },
  "remoteUser": "node"
}
```

- [ ] **Step 2: Create `.devcontainer/post-create.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail
# No `corepack enable` here. The node image installs node under root-owned
# /usr/local with no shims baked in, so the unprivileged `node` user this
# script runs as cannot write them - `corepack enable` fails with EACCES and
# aborts the script before the install, leaving the codespace with no
# dependencies and a red post-create log. The image ships a pnpm shim already.
pnpm install --frozen-lockfile
echo "orders-api ready. Run: pnpm verify"
```

- [ ] **Step 3: Write `curriculum/setup.md`**

This is a long, exact runbook. It must contain, verbatim, the following sections.

````markdown
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Setup — provisioning the Northwind GitHub environment

Lab 00 is this document. Read it end to end before running anything: several
steps create things that are outward-facing (an organization, a second account,
three repositories) and one of them **moves this repository** into the new
organization.

Estimated time: 45 minutes.

---

## 0. Before you start — your machine

### 0.0 Claim your names

This curriculum is designed to be forked, so it never hard-codes your account or
your organization. Every name it uses is **derived from your GitHub account**,
because GitHub organization logins and usernames share one global namespace — a
fixed name could only ever belong to one person.

Source the environment file to resolve them:

```bash
source curriculum/scripts/env.sh || echo "env.sh failed - fix the error it printed before continuing"
```

It sets these, and you can override any of them by exporting first:

| Variable | What it is | Default |
|---|---|---|
| `GITHUB_USER` | your GitHub account | detected from the active `gh` session |
| `ORG_LOGIN` | the organization you will create in §2 | `${GITHUB_USER:0:32}-emu` |
| `TEACHME` | the teammate simulator account you will create in §1 | `${GITHUB_USER:0:32}-mate` |
| `REHEARSAL_ORG` | the throwaway organization the labs are rehearsed in | `${GITHUB_USER:0:29}-rehearsal` |
| `REPO_SLUG` | the repository the labs target | `${ORG_LOGIN}/xghcollab` |
| `XGH_TIER` | which environment is targeted | `learner` |

The bases are truncated so the suffix still fits inside GitHub's 39-character
limit, and a trailing hyphen is stripped because GitHub rejects two hyphens in
a row.

**The kit always runs as you.** `GITHUB_USER` is resolved once per shell and
then frozen, so switching `gh` to the teammate account does **not** change what
the labs target — they keep pointing at your own organization, which is what
you want. To act as the teammate for a single command, pass the teammate's
token instead of switching accounts:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

Check what you got:

```bash
echo "$GITHUB_USER  ->  $ORG_LOGIN  /  $TEACHME"
```

Expected: your own handle, then two names derived from it — for example
`ada  ->  ada-emu  /  ada-mate`.

> If you **forked** this repository, `GITHUB_USER` is *your* handle, not the
> original author's — a fork does not carry the author's identity with it.
> Run `source curriculum/scripts/env.sh` again in every new terminal you use
> for the labs.

### 0.1 Fix the git transport (do this first)

Git over HTTPS fails intermittently on some corporate networks with:

```
fatal: unable to access 'https://github.com/...': OpenSSL SSL_read: Connection was reset
```

This is HTTP/2 negotiation, not a credential problem. Force HTTP/1.1:

```bash
git config --global http.version HTTP/1.1
git config --global http.postBuffer 524288000
```

Verify by running `git fetch origin` five times in a row — it should print
nothing at all each time.

### 0.2 Check your toolchain

```bash
node --version    # v24 or newer
pnpm --version    # 10 or newer
gh --version      # 2.x
gh auth status    # signed in, token scopes visible
docker --version  # needed only for `act` in Lab 06
bash --version    # Git Bash on Windows, or bash 4+ elsewhere
```

If `pnpm` is missing: `corepack enable && corepack prepare pnpm@10 --activate`.

**On Windows, every script in this curriculum is Bash.** Run them in the Git
Bash that ships with Git for Windows — not in PowerShell or Command Prompt.
Always invoke one as `bash curriculum/scripts/probe-capabilities.sh`; do not
rely on the executable bit, which git does not record on Windows, so
`./script.sh` works for one person and fails for the next. The full toolchain,
with a Windows install command for every entry, is in
`curriculum/toolchain.md`.

### 0.3 Give `gh` the scopes the labs need

`gh project` (Lab 03) needs the `project` scope. Without it:

```
error: your authentication token is missing required scopes [read:project]
```

Provisioning the organization needs `admin:org` as well — creating teams,
inviting the teammate, granting team access, and removing the organization in
the rehearsal are all organization-administration calls, and `read:org` is
read-only.

```bash
gh auth refresh -s project,admin:org
```

Re-check with `gh auth status`. The scope list should now include `project`
and `admin:org`.

> **Scopes are necessary but not sufficient.** You must also be the **owner**
> of the organization you are managing. The calls in §2 and §4 fail with a
> permission error if you are only a member of an organization someone else
> owns.

---

## 1. Create the teammate simulator account

**Why.** GitHub will not let you approve a pull request that you authored. Code
review, "request changes", code-owner enforcement and a multi-actor audit
trail all involve two parties. One account can describe them; only two can
perform them.

**Rules for this account.**

- Use an email address you control. Plus-addressing (`you+teammate@yourdomain`)
  works.
- Pick a handle that cannot be mistaken for a real person — not a real
  colleague's name. The default is derived from your own handle, so it cannot
  collide with anyone else's: `yourhandle-mate` (see `$TEACHME` in §0.0).
- Set the display name to `Alex (teammate simulator)` so every screenshot and
  review comment says what it is.
- Enable two-factor authentication.
- Keep it strictly for this training. GitHub's Terms of Service allow one
  personal account per person plus accounts for organizational and automation
  purposes; a clearly-labelled training simulator is the latter kind. **Read
  the current terms yourself before creating it** — they change, and this
  document is not legal advice.
- Never give it access to anything outside this organization.

**Create it:** <https://github.com/signup> — use the handle in `$TEACHME` from
§0.0.

Then give `gh` a second session:

```bash
gh auth login          # sign in as the teammate, in a second terminal
gh auth status         # both accounts listed
```

**You never need to `gh auth switch`.** The kit always runs as *you*, so
switching would only change which account the `gh` calls use — and the labs
deliberately keep targeting your own organization. To act as the teammate for a
single command, pass their token instead:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

> This `GH_TOKEN=...` pattern is how a real service-account reviewer bot is
> wired. It is not a lab trick.

**Also:** open a second browser profile (Chrome → Settings → Profiles → Add) and
sign the teammate in there. You need both sessions live at the same time to
play author and reviewer.

---

## 2. Create the organization and the teams

### 2.1 Create the organization

**GitHub does not expose organization creation on github.com.** There is no
`POST /orgs` in the REST API — the only route is `POST /admin/organizations`,
and its own documentation says it is "only available to authenticated site
administrators. Normal users will receive a `404` response." On github.com,
creating an organization is a browser flow.

Go to <https://github.com/organizations/new> and create it:

- **Organization name:** anything — it is cosmetic.
- **Contact email:** an address you control.
- **Plan:** the Free plan.
- **Login:** it must be exactly `$ORG_LOGIN` from §0.0. If GitHub says the name
  is taken, pick another, then `export ORG_LOGIN=<something-else>` and
  re-source `env.sh` before continuing.

Then verify from the command line:

```bash
gh api "orgs/${ORG_LOGIN}" --jq .login
```

Expected: your organization login.

> **The login is global and permanent.** It is namespaced by your own account
> so that no two people running this curriculum can ask for the same one — but
> once claimed, that name belongs to you for good.

### 2.2 Create the three teams

```bash
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-core \
  -f description='Core money logic' -f privacy=closed
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-platform \
  -f description='Platform and APIs' -f privacy=closed
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-web \
  -f description='Web clients' -f privacy=closed
```

### 2.3 Add the teammate to the organization

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/memberships/${TEACHME}" --jq .state
```

Expected: `pending`.

> The endpoint is `/memberships/`, not `/members/`. `/members/` is a read-only
> list, and reading `.state` from it returns nothing at all — worth knowing,
> because the two paths sit one word apart and the failure is silent.

> If GitHub asks for two-factor authentication on the invitation, complete it —
> the invitation is not usable until you do.

**The teammate must accept.** A membership stays `pending` until the invitee
accepts it in the browser, and a team membership cannot become `active` while
the organization membership is pending. As the teammate, open the invitation
email, accept it, and confirm:

```bash
gh api "orgs/${ORG_LOGIN}/members/${TEACHME}" --jq .state
```

Expected: `active`.

### 2.4 Fill in the team topology

The three teams have deliberately **asymmetric** membership, so that Lab 00's
least-privilege drill and Lab 12's offboarding drill have something real to
operate on:

| Team | Members |
|---|---|
| `team-core` | you and the teammate |
| `team-platform` | you |
| `team-web` | the teammate |

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/memberships/${TEACHME}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/memberships/${GITHUB_USER}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_PLATFORM}/memberships/${GITHUB_USER}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_WEB}/memberships/${TEACHME}"
```

Verify each one — this endpoint returns the membership object, so `.state` is
readable:

```bash
for t in "$TEAM_CORE" "$TEAM_PLATFORM" "$TEAM_WEB"; do
  for u in "$GITHUB_USER" "$TEACHME"; do
    printf '%-16s %-20s ' "$t" "$u"
    gh api "orgs/${ORG_LOGIN}/teams/$t/memberships/$u" --jq .state 2>/dev/null || echo "-"
  done
done
```

Expected: `active` for the four pairs in the table above, and `-` for the rest.

---

## 3. Create the sibling repositories and move this repository in

### 3.1 Create the three sibling repositories

```bash
gh repo create "${ORG_LOGIN}/platform-api" --public --add-readme
gh repo create "${ORG_LOGIN}/shared-lib"   --public --add-readme
gh repo create "${ORG_LOGIN}/web-app"      --public --add-readme
```

Lab 10 builds a shared tax-table module in `platform-api` and consumes it from
`web-app`. You will write that module yourself in Lab 10 — these repositories
start empty on purpose.

### 3.2 Move this repository into the organization

**This is the step that makes the rest of the curriculum real.** Three
capabilities in later labs are *impossible* in a personal-account repository on
the Free plan:

1. **Restrict who can push** to a protected branch — available in public repos
   owned by a *GitHub Free organization* only.
2. **Ruleset bypass lists** — "actors may only be added to bypass lists when
   the repository belongs to an organization."
3. **Team-based CODEOWNERS** — `@your-org/team-core` only resolves if the team
   is in the organization that owns the repository. In this run that is
   `@${ORG_LOGIN}/team-core`.

```bash
gh api --method POST "repos/${GITHUB_USER}/xghcollab/transfer" -f "new_owner=${ORG_LOGIN}"
git remote set-url origin "https://github.com/${REPO_SLUG}.git"
git fetch origin
```

GitHub permanently redirects the old URL, so any bookmark still works.

> **Reversible.** To move it back:
> `gh api --method POST repos/$ORG_LOGIN/xghcollab/transfer -f new_owner=$GITHUB_USER`

---

## 4. Grant the teams access

This has to happen **after** §3, because the repository must belong to the
organization before a team can be granted access to it. GitHub says so
explicitly: "The repository must be owned by the organization… You will get a
`422 Unprocessable Entity` status if you attempt to add a repository to a team
that is not owned by the organization."

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/repos/${REPO_SLUG}" -f permission=push
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_PLATFORM}/repos/${REPO_SLUG}" -f permission=push
```

> The route is `/teams/{slug}/repos/{owner}/{repo}`. There is no `/pulls/`
> segment in the GitHub API path for this operation.

Verify:

```bash
gh api "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/repos/${REPO_SLUG}" --jq .permissions
```

Expected: `push`.

### 4.1 Least-privilege drill

Access is granted deliberately, per team, and is auditable — not scattered
across twelve direct invitations. This drill proves the boundaries are real.

Give the teammate `Triage` on `web-app`:

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_WEB}/repos/${REPO_WEB_APP}" -f permission=triage
```

`team-core` already has `push` on the lab repository from §4, so the teammate
inherits `push` there.

Now **as the teammate**, attempt each of these and record what actually
happened — some will succeed and some will not, and which one is the lesson:

| # | Attempt | Command |
|---|---|---|
| a | push a branch to the lab repository | `git push origin lab/00-drill` |
| b | merge a pull request | `gh pr merge <n> --repo "$REPO_SLUG" --admin` |
| c | change repository settings | `gh api --method PATCH "repos/${REPO_SLUG}" -F has_issues=false` |
| d | create a branch in `web-app` | `gh api --method POST "repos/${REPO_WEB_APP}/git/refs" -f ref=refs/heads/lab/00-drill` |

Run them as the teammate without switching accounts:

```bash
export GH_TOKEN="$(gh auth token --user "$TEACHME")"
```

Then write one paragraph in `docs/onboarding/01-first-week.md` recording what
each permission level could and could not do, and what surprised you.

---

## 5. Enable the repository features the labs use

```bash
# Discussions (Lab 02)
gh api --method PATCH "repos/${REPO_SLUG}" -F has_discussions=true

# Dependabot security alerts (Lab 11). This enables the vulnerability-alerts
# feed only - Dependabot's *version update* pull requests come from
# .github/dependabot.yml, which the kit already contains.
gh api --method PUT "repos/${REPO_SLUG}/vulnerability-alerts"
```

---

## 6. Personalise the templates

One file in this repository has to name your organization literally, because a
file committed to git cannot read a shell variable:
`.github/ISSUE_TEMPLATE/config.yml`. It ships with a `{{ORG_LOGIN}}` placeholder.
Substitute it once, now that you know your organization's login:

```bash
sed -i.bak "s|{{ORG_LOGIN}}|$ORG_LOGIN|g" .github/ISSUE_TEMPLATE/config.yml
rm .github/ISSUE_TEMPLATE/config.yml.bak
```

> `sed -i.bak`, not `sed -i` — BSD `sed`, the one macOS ships, cannot edit in
> place without the backup suffix. Delete the `.bak` afterwards.

Check it worked:

```bash
grep -n "github.com" .github/ISSUE_TEMPLATE/config.yml
```

Expected: two URLs, both naming your organization, and no `{{ORG_LOGIN}}` left.

Commit it — it belongs to Lab 00:

```bash
git add .github/ISSUE_TEMPLATE/config.yml
git commit -m "chore: personalise issue template links for this environment"
```

---

## 7. Probe what is actually available

```bash
bash curriculum/scripts/probe-capabilities.sh
```

Read the table. This is the *real* plan matrix for your environment — not
what a blog post says. Write it down; Lab 12 turns it into
`curriculum/enterprise-mapping.md`.

---

## 8. Optional — Codespaces

If you have GitHub Codespaces enabled on your account, this repository now has
a `.devcontainer/`. Open a codespace and you get a provisioned Node 24
environment with `pnpm`, `gh` and Docker already installed — the same
environment every other engineer on the team would use.

Free tier: 120 core hours per month on a personal account.

---

## 9. Done — check your work

```bash
bash curriculum/labs/00-setup/verify.sh
```

All assertions must pass before you start Lab 01.

From here on, every command in this curriculum reads its target from
`env.sh`. If you open a new terminal, run `source curriculum/scripts/env.sh`
again before running a lab — and if it prints an error, fix that first. Every
lab reads the organization and repository names from it.

````
- [ ] **Step 4: Verify the devcontainer JSON is valid**

Run:
```bash
node -e "JSON.parse(require('fs').readFileSync('.devcontainer/devcontainer.json','utf8')); console.log('ok')"
```
Expected: `ok`

- [ ] **Step 5: Commit**

```bash
git add .devcontainer curriculum/setup.md
git commit -m "docs: add devcontainer and environment provisioning runbook"
```

---

## Phase 3 — Curriculum meta docs and helper scripts

### Task 3.1: Curriculum README and feature glossary

**Files:**
- Create: `curriculum/README.md`
- Create: `curriculum/feature-glossary.md`

**Interfaces:**
- Consumes: the lab directory names produced in Phase 4 (the README references them; write it after Phase 4 if the names drift, but the names are fixed by the spec)
- Produces: the learner's entry point and the breadth reference

- [ ] **Step 1: Write `curriculum/README.md`**

````markdown
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# The GitHub Collaboration Curriculum

Twelve labs that teach enterprise GitHub collaboration by performing it, plus
a `00-setup` onboarding unit that provisions the environment. Roughly ten to
twelve hours in total, about an hour per lab.

> **This directory is a training overlay.** A real enterprise repository would
> not contain it. Delete this directory before your repository goes to
> production — that sentence is itself one of the lessons.

## How to use it

1. Read [`setup.md`](setup.md) and complete it. That is Lab 00, and it is a
   prerequisite for everything else.
2. Work the labs **in order**. Each one builds on the state the previous one
   left behind, and the final git history is meant to tell the story of all
   twelve.
3. Each lab ends with a **merged pull request** and a verification script that
   asserts the GitHub-side state actually changed.

| Lab | Topic | Produces |
|---|---|---|
| [00](labs/00-setup/) | Provision the environment | Org, teams, repositories, teammate account |
| [01](labs/01-issue-to-pr/) | Issue → branch → PR | `src/application/exportReport.ts` extended with `exportOrderCsv`, `docs/api/orders-export.md` |
| [02](labs/02-triage-and-discuss/) | Triage and discuss | `docs/adr/ADR-0001-export-status-transport.md` |
| [03](labs/03-iteration-board/) | The iteration board | A Projects v2 board with custom fields |
| [04](labs/04-code-review/) | Code review, both sides | Review threads, an approval, a recorded bypass |
| [05](labs/05-branch-rules/) | Make the rules real | `.github/rulesets/main.json`, branch protection |
| [06](labs/06-ci-gate/) | CI as the gate | The full CI pipeline, required status checks |
| [07](labs/07-ownership-codeowners/) | Ownership is code | `.github/CODEOWNERS`, a `codeowner-approval` job |
| [08](labs/08-release-environments/) | Release, gated by a human | Environments, deployment gates, a release |
| [09](labs/09-hotfix-path/) | The hotfix path | `docs/runbooks/hotfix.md`, `docs/runbooks/rollback.md` |
| [10](labs/10-innersource-reuse/) | InnerSource: reuse across teams | A cross-repo PR, a shared package |
| [11](labs/11-supply-chain-security/) | Supply chain and secrets | CodeQL, Dependabot, a blocked secret push |
| [12](labs/12-governance-drill/) | Governance and the audit trail | `curriculum/scripts/audit-trail.sh`, an offboarding drill |

## The three ideas everything serves

1. **Visibility** — who is working on what, where it went, where it is stuck.
   Answered by Issues, Projects and Discussions.
2. **Enforceability** — rules that hold under deadline pressure, because the
   platform applies them rather than a person remembering them. Answered by
   branch protection, rulesets, required status checks and CODEOWNERS.
3. **Traceability** — from requirement to code to review to deployment, one
   query. Answered by linked issues, recorded reviews, and an audit trail.

## Reference

- [`enterprise-mapping.md`](enterprise-mapping.md) — what GitHub Enterprise adds, and what this curriculum emulates
- [`feature-glossary.md`](feature-glossary.md) — the breadth of GitHub's collaboration features
- [`toolchain.md`](toolchain.md) — the tools, and which lab uses each
- [`specs/`](specs/) — the design spec this curriculum was built from

## Where to look when you are stuck

- Each lab has a `hints.md` with three escalating levels of nudge. Read one
  level, try again, read the next.
- `curriculum/labs/verify-all.sh` runs every verification script in order and
  lists the labs that failed.
- `curriculum/scripts/reset.sh` returns the environment to a clean slate if
  you want to restart a lab.
````

- [ ] **Step 2: Write `curriculum/feature-glossary.md`**

A reference table, not a tutorial. Required entries (from the source discussion,
expanded): Issues; Issue types; Issue dependencies and sub-issues; Labels; Milestones; Discussions; Projects v2 (custom fields, iterations, views, roadmap, formulas); Pull Requests; PR templates; Draft PRs; Reviews and review threads; CODEOWNERS; Branch protection; Rulesets; GitHub Actions; Environments and deployment protection rules; Releases; Packages; Codespaces; Copilot; GitHub Apps; Personal access tokens (classic and fine-grained); Merge queue; CodeQL; Dependabot; Secret scanning and push protection; Dependency review; SBOM and artifact attestations; Webhooks; REST and GraphQL APIs; Audit log; Enterprise Managed Users; SAML SSO; Insights and repository analytics; Security advisories.

Each entry gets: **what it is** (one sentence), **who uses it**, **the question it answers**, and **which lab exercises it** (or "not exercised — see the enterprise mapping"). Use a definition-list format, one block per feature, in the order above.

Finish with a short closing entry, **for context only**: GitLab, Bitbucket and
Azure DevOps. They solve the same problems with different vocabulary, and
knowing which GitHub feature maps to which is what makes a collaboration policy
portable. None of them is exercised by a lab.

- [ ] **Step 3: Commit**

```bash
git add curriculum/README.md curriculum/feature-glossary.md
git commit -m "docs: add curriculum readme and GitHub feature glossary"
```

---

### Task 3.2: Enterprise mapping and toolchain docs

**Files:**
- Create: `curriculum/enterprise-mapping.md`
- Create: `curriculum/toolchain.md`

**Interfaces:**
- Consumes: `curriculum/scripts/probe-capabilities.sh` and its output; the §8 table from the design spec
- Produces: the two reference documents the learner consults when asking "what would a real enterprise do here?"

- [ ] **Step 1: Write `curriculum/enterprise-mapping.md`**

Structure — one table row per capability, then a "how this curriculum emulates it" section per Enterprise-only capability:

```markdown
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Enterprise mapping

What GitHub Enterprise adds on top of what you have, feature by feature, and
what this curriculum does instead where Enterprise is required.

## How to read this

- **Available** — real, on your plan, exercised in a lab.
- **Emulated** — the real mechanism does not exist on your plan; the lab
  teaches a faithful stand-in and says so.
- **Documented** — Enterprise only. The lab explains the feature and the risk
  it addresses, and does not pretend to reproduce it.

## The matrix

| Capability | Status | Where |
|---|---|---|
| Issues, issue types, sub-issues, dependencies | Available | Lab 01, Lab 02 |
| Discussions (repo and org) | Available | Lab 02 |
| Projects v2, custom fields, iterations, views | Available | Lab 03 |
| Milestones | Available | Lab 02 |
| Pull Requests, templates, draft PRs | Available | Lab 01, Lab 04 |
| Code review, inline comments, threads | Available | Lab 04 |
| Branch protection | Available | Lab 05 |
| Rulesets (repo level) | Available | Lab 05, Lab 09 |
| Rulesets — commit-message rules | Available | Lab 05 |
| Rulesets — bypass lists | Available (org repo) | Lab 05, Lab 09, Lab 12 |
| Rulesets — org-wide, many repos | **Emulated** | Lab 05, Lab 12 |
| Restrict who can push | Available (Free org, public repo) | Lab 05 |
| Require review from code owners | Available (public repo) | Lab 07 |
| Merge queue | **Documented** | Lab 09 |
| Actions, environments, required reviewers | Available (public repo) | Lab 06, Lab 08 |
| Releases, Packages | Available | Lab 08, Lab 10 |
| CODEOWNERS | Available | Lab 07 |
| Dependabot, CodeQL, secret push protection | Available (public repo) | Lab 11 |
| Actions OIDC | Available | Lab 08 |
| Org audit log | **Emulated** | Lab 12 |
| Enterprise Managed Users | **Emulated** | Lab 12 |
| SAML SSO, SCIM, IP allow list | **Documented** | — |
| Internal repositories | **Documented** | Lab 10 |
| Merge conflict / stale-approval / multiple-approver variants | varies | Edge cases inside Labs 04, 05, 09 |

## Sources consulted for this baseline

- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans`
  — per-plan feature lists.
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches`
  — "Protected branches are available in public repositories with GitHub Free and
  GitHub Free for organizations"; "Actors may only be added to bypass lists when
  the repository belongs to an organization"; "You can enable branch
  restrictions in public repositories owned by a GitHub Free organization…"
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets`
  — "Rulesets are available in public repositories with GitHub Free and GitHub
  Free for organizations"; "A ruleset… applies to a repository **or to multiple
  repositories in an organization for customers on GitHub Team and GitHub
  Enterprise plans**"; and the aggregation rule: *"If the same rule is defined
  in different ways across the aggregated rulesets, the most restrictive version
  of the rule applies."*
- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans`
  — "120 GitHub Codespaces core hours per month", "500 MB GitHub Packages
  storage", "Deployment protection rules for public repositories", "Team access
  controls for managing groups" (Free for organizations).

## Corrections found during design

These three are the ones most likely to be reintroduced by accident, so they
are written down rather than left implicit in the matrix:

1. **Org-wide rulesets are Team/Enterprise**, not available on a Free org. A
   Free organization applies rulesets per repository only.
2. **Required code-owner review is available on public repos on Free** — it is
   not a Team/Enterprise-only feature. (The *ruleset* rule
   `pull_request.require_code_owner_review` is the paid variant; the
   branch-protection sub-setting is Free on public repositories.)
3. **Branch push restrictions and ruleset bypass lists require an org-owned
   repository.** A personal-account repository on the Free plan cannot use
   either, which is why Lab 00 transfers this one into an organization.

## If you make the repository private

The baseline above assumes a **public** repository, and the curriculum is built
on that. Making it private changes the free-plan feature set materially:
Actions minutes become metered, CodeQL for private repositories is not
available on the Free plan, and secret scanning is not enabled by default. If
you switch, re-run the probe and correct the rows that disagree — that is what
the "Your environment's actual results" section below is for.

## Enterprise-only capabilities in detail

### Org-wide rulesets — emulated

An organization-level ruleset applies one policy to every repository in the
organization and, on Enterprise, can be *required* so individual repositories
cannot opt out. It is not available on the Free organization plan.

**How the curriculum teaches it.** Lab 05 has you try to create one and read
the API's refusal. Then it shows the pattern the Enterprise feature automates:
one ruleset JSON file, applied to every repository by a script. That script is
exactly what an organization without org-level rulesets runs, and it is what
you would write anyway so that the policy lives in version control.

### Org audit log — emulated

The Enterprise audit log is a queryable record of every administrative action
across the organization, streamed to a SIEM.

**How the curriculum teaches it.** `curriculum/scripts/audit-trail.sh`
reconstructs the same answers from the public API: which PRs touched a path,
who reviewed them, which merges bypassed a rule, which commits reached
production and which approval unblocked each deployment.

### Enterprise Managed Users — emulated

EMU ties the lifecycle of a GitHub account to the identity provider. When
someone leaves the company, access ends automatically.

**How the curriculum teaches it.** Lab 12 runs the manual version for real:
remove the teammate from the organization and its teams, revoke their token,
prove the access is gone, and write the checklist you would run. The lesson
is that the manual process is the one that gets skipped — which is exactly
why enterprises buy EMU.

### Merge queue — documented

A merge queue re-tests each pull request against the current state of the
target branch before merging it, so a PR cannot be green when it was opened
and red when it lands.

**Why it matters.** It fixes a class of bug that no amount of status checking
fixes: `main` moving underneath an approved PR.

**Why the curriculum does not emulate it.** It cannot be emulated faithfully;
a local rebase-and-retest is a different mechanism with different guarantees.
Lab 09 teaches it as the modern answer and asks what it would and would not
have solved.

### SAML SSO, SCIM, IP allow list — documented

Identity and network controls rather than collaboration mechanics. Documented
with the risk each addresses; not reproduced.
```

After writing, run the probe from Lab 00 and **fill in the "Your environment's
actual results" section below** with the real output. Keep the Available /
Emulated / Documented markers in the matrix — they are the classification the
matrix exists to convey. The probe tells you where *your* plan differs from the
baseline, not where to reclassify the feature. Note every row that disagrees,
and say why.

```markdown
## Your environment's actual results

Paste the output of `bash curriculum/scripts/probe-capabilities.sh` here, and
note every row that disagrees with the matrix above. The disagreements are the
interesting part.
```

- [ ] **Step 2: Write `curriculum/toolchain.md`**

Structure: three tables — **Required** (used by a lab; the lab is blocked without it), **Recommended** (materially improves a lab), **Explore** (worth knowing about). Each row: tool, what it does, which lab uses it, install command for Windows, install command for macOS/Linux, and a fallback if the install is not possible (usually: run it in CI via a pinned action, or via Docker).

Required tools:

| Tool | What it does | Lab | Windows install | macOS/Linux install | Fallback |
|---|---|---|---|---|---|
| **Git for Windows (Git Bash)** | the shell every script in this kit runs under | all | `winget install Git.Git` | `brew install git` | run the kit in WSL2, or in the devcontainer |
| **Node.js 24** | the runtime the substrate is built on | all | `winget install OpenJS.NodeJS` | `nvm install 24` | use the devcontainer (`.devcontainer/`) |
| **pnpm 10** | the package manager, and the lockfile's author | all | `corepack enable && corepack prepare pnpm@10 --activate` | `corepack enable && corepack prepare pnpm@10 --activate` | `npm i -g pnpm@10` |
| **jq** | extracts fields from the JSON `gh api` returns; every script depends on it | all | `winget install jqlang.jq` | `brew install jq` | use `gh --jq` instead of piping through jq |
| `gh` | the GitHub CLI — every API call in the kit goes through it | all | `winget install GitHub.cli` | `brew install gh` | the `gh` preinstalled in Codespaces, or in the devcontainer |
| `act` | runs a GitHub Actions workflow locally | 06 | `choco install act` | `brew install act` | read the workflow; debug in CI instead |
| `actionlint` | lints workflow YAML | 06, 08 | `go install github.com/rhysd/actionlint/cmd/actionlint@latest` | `go install github.com/rhysd/actionlint/cmd/actionlint@latest` | `docker run --rm -v "$PWD:/repo" rhysd/actionlint:latest` |
| `zizmor` | lints GitHub Actions workflows for security mistakes | 06 | `pip install zizmor` | `pipx install zizmor` | `uvx zizmor` |
| `gitleaks` | scans the history for secrets | 11 | `choco install gitleaks` | `brew install gitleaks` | `docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:latest` |
| `osv-scanner` | scans the dependency tree against the OSV database | 11 | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `pnpm audit --audit-level=high` |
| `semgrep` | runs the custom rules Lab 11 writes | 11 | `pip install semgrep` | `pipx install semgrep` | `docker run --rm -v "$PWD:/repo" semgrep/semgrep:latest` |
| `lefthook` | runs the git hooks the way CI runs them | 06 | `pnpm add -D lefthook` | `pnpm add -D lefthook` | git hooks via `core.hooksPath` |
| `commitlint` | enforces the conventional-commit rule | 05, 06 | `pnpm add -D @commitlint/cli @commitlint/config-conventional` | `pnpm add -D @commitlint/cli @commitlint/config-conventional` | none needed — CI enforces it |
| `changesets` | versions and changelogs the release | 08 | `pnpm add -D @changesets/cli` | `pnpm add -D @changesets/cli` | tag releases by hand |

Note in the doc, and state it before the table: **the shell is part of the
toolchain.** Every `curriculum/scripts/*.sh` file and every lab's `verify.sh` is
a Bash 4 script and runs under the Git Bash that ships with Git for Windows.
Always invoke one as `bash path/to/script.sh` — do not rely on the executable
bit, which git does not record on Windows, so `./script.sh` works for one
person and fails for the next. Nothing in the kit needs WSL and nothing needs
a Linux container. Cross-reference `curriculum/PORTABILITY.md`.

Note in the doc: `go install` writes to `$(go env GOPATH)/bin`. On Windows that
is `%USERPROFILE%\go\bin`; on macOS and Linux it is `$HOME/go/bin`. It must be
on `PATH` — check with `go env GOPATH` and add the `bin` directory to your
shell profile. Never hard-code the path: it depends on the account, not on the
repository.

Recommended tools: Renovate, `syft`, `cosign`, `sops`+`age`, `delta`, `bat`,
`gh` extensions (`gh-dash`, `gh-skyline`, `gh-poi` — install with
`gh extension install <owner>/<repo>`), GitHub Codespaces, `gh` multi-account
workflow (Lab 00).

Explore tools: Danger JS, `jj`, `kustomize`/`helm`, SonarQube, `semgrep ci`.

- [ ] **Step 3: Commit**

```bash
git add curriculum/enterprise-mapping.md curriculum/toolchain.md
git commit -m "docs: add enterprise feature mapping and toolchain reference"
```

---

### Task 3.3: Helper scripts — verification harness, audit trail, reset, verify-all

**Files:**
- Create: `curriculum/scripts/verify-harness.sh`
- Create: `curriculum/scripts/audit-trail.sh`
- Create: `curriculum/scripts/reset.sh`
- Create: `curriculum/labs/verify-all.sh`

**Interfaces:**
- Consumes: `curriculum/scripts/env.sh`
- Produces:
  - `verify-harness.sh` — exports `ok`, `bad`, `check`, `check_contains`, `finish`, and the counters `$VERIFY_PASSED` / `$VERIFY_FAILED`
  - `audit-trail.sh` — prints a table of merged pull requests, reviews, commits, deployments, workflow runs, rulesets and rule bypass candidates; `--since 90d` filters the window, `--format json` emits one JSON document, and the script exits non-zero if a section cannot be read
  - `reset.sh` — closes the `lab:*` issues, deletes the lab branches (`feat/`, `fix/`, `docs/`, `chore/`, `hotfix/`, `lab/`), deletes the `lab:*` labels, deletes the `v1.4` milestone, deletes the lab project, and removes the lab rulesets (`main-protection`, `hotfix-track`) and lab environments (`staging`, `production`) — after a confirmation, or immediately with `--yes`
  - `verify-all.sh` — runs every lab's `verify.sh` in order from the repository root, prints a summary, exits non-zero if any lab fails

- [ ] **Step 1: Write `curriculum/scripts/verify-harness.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Shared assertion harness. Every lab's verify.sh sources this.
# Exposes: ok bad check check_contains finish
# Sets:    VERIFY_PASSED VERIFY_FAILED

VERIFY_PASSED=0
VERIFY_FAILED=0

if [ -t 1 ]; then
  C_OK=$'\033[32m'; C_BAD=$'\033[31m'; C_OFF=$'\033[0m'
else
  C_OK=''; C_BAD=''; C_OFF=''
fi

ok()   { printf '  %sPASS%s  %s\n' "$C_OK"  "$C_OFF" "$1"; VERIFY_PASSED=$((VERIFY_PASSED + 1)); }
bad()  { printf '  %sFAIL%s  %s\n' "$C_BAD" "$C_OFF" "$1"; printf '        expected: %s\n' "$2"; printf '        actual:   %s\n' "$3"; VERIFY_FAILED=$((VERIFY_FAILED + 1)); }

# check <description> <expected> <actual>   (string equality)
check() {
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "$2" "$3"; fi
}

# check_contains <description> <needle> <haystack>
# An empty needle matches every haystack, so an assertion whose needle failed to
# compute would report PASS. An assertion that asserts nothing is worse than a
# missing one, so an empty needle is a failure in its own right.
check_contains() {
  if [ -z "$2" ]; then
    bad "$1" "a non-empty needle" "(the needle was empty)"
    return 1
  fi
  case "$3" in
    *"$2"*) ok "$1" ;;
    *)      bad "$1" "contains: $2" "$3"; return 1 ;;
  esac
}

finish() {
  printf '\n%s: %d passed, %d failed\n' "${1:-lab}" "$VERIFY_PASSED" "$VERIFY_FAILED"
  [ "$VERIFY_FAILED" -eq 0 ]
}
```

- [ ] **Step 2: Write `curriculum/scripts/audit-trail.sh`**

```bash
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
```

- [ ] **Step 3: Write `curriculum/scripts/reset.sh`**

```bash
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
```

- [ ] **Step 4: Write `curriculum/labs/verify-all.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Runs every lab's verification script in order and lists the ones that failed.
# Run it from anywhere: the script moves to the repository root first, because
# the lab scripts use repository-root-relative paths.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The lab scripts expect to run from the repository root.
REPO_ROOT="$(git -C "${SCRIPT_DIR}" rev-parse --show-toplevel 2>/dev/null || true)"
if [ -z "${REPO_ROOT}" ]; then
  REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
fi
cd "${REPO_ROOT}" || { echo "cannot enter the repository root: ${REPO_ROOT}" >&2; exit 1; }

failed=0
declare -a results

for lab in "${SCRIPT_DIR}"/[0-9][0-9]-*/; do
  name="$(basename "$lab")"
  script="${lab}verify.sh"
  [ -f "$script" ] || continue

  printf '\n=== %s ===\n' "$name"
  if bash "$script"; then
    results+=("PASS  ${name}")
  else
    results+=("FAIL  ${name}")
    failed=$((failed + 1))
  fi
done

printf '\n==================== SUMMARY ====================\n'
for line in ${results[@]+"${results[@]}"}; do printf '%s\n' "$line"; done
printf '\n%s lab(s) failing\n' "$failed"
[ "$failed" -eq 0 ]
```

- [ ] **Step 5: Verify the harness and scripts parse**

Run:
```bash
bash -n curriculum/scripts/verify-harness.sh && \
bash -n curriculum/scripts/audit-trail.sh && \
bash -n curriculum/scripts/reset.sh && \
bash -n curriculum/labs/verify-all.sh && \
echo "all scripts parse"
```
Expected: `all scripts parse`

- [ ] **Step 6: Commit**

```bash
git add curriculum/scripts curriculum/labs/verify-all.sh
git commit -m "feat: add verification harness, audit trail and reset scripts"
```

---

## Phase 4 — The labs

Each lab is one task. Every lab directory contains three files with identical
structure:

| File | Purpose |
|---|---|
| `README.md` | Scenario, tasks, exact commands, success criteria, "What this solves", "Enterprise reality", "Resume point" |
| `hints.md` | Three escalating levels of nudge. Never the answer. |
| `verify.sh` | Bash script asserting the GitHub-side state changed. Sources `verify-harness.sh`. |

**Every `README.md` follows this exact section order**, so the learner never
re-reads instructions:

```
# Lab NN — <title>
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** …
**Estimated time:** NN minutes
**Prerequisites:** Lab NN (or "none")

## What you will practise
## Tasks
### 1. …
## Success criteria
## What this solves
## Enterprise reality
## Resume point
<the `git rev-parse HEAD` of `main` when you started this lab>
```

**Every lab `README.md` and `hints.md` begins with the training banner**, exactly
as the template shows — the first line of `hints.md`, and the line immediately
below the `# Lab NN — <title>` heading in `README.md`:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

A lab file without that line fails the delivery gate, which greps every
`curriculum/**/*.md` for it. The `Resume point` section carries the **SHA** of
`main` when the lab started — the literal commit id, not the command that
produces it.

**From Lab 05 on, every pull request to `main` needs the teammate's
approval** — as the second seat, after your last push. The Lab 05 ruleset
requires one approving review *and* `require_last_push_approval`, so an
approval given before your final commit does not count. If you have not swapped
accounts, your PR will sit at "Expected — Waiting for review".

**Every `verify.sh` follows this shape:**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

# … assertions using ok / bad / check / check_contains …

finish "Lab NN"
```

> **From Lab 05 on, every pull request to `main` needs the teammate's
> approval** — as the second seat, after your last push. If you have not
> swapped accounts, your PR will sit at "Expected — Waiting for review".

The tasks below specify, per lab: the scenario, the exact commands, the exact
assertions `verify.sh` must make, and the product artifacts the lab produces.
Authoring the prose is the deliverable of each task.

---

### Task 4.1: Lab 00 — Provision the environment

**Files:**
- Create: `curriculum/labs/00-setup/README.md`
- Create: `curriculum/labs/00-setup/hints.md`
- Create: `curriculum/labs/00-setup/verify.sh`

**Interfaces:**
- Consumes: `curriculum/setup.md` (the runbook), `env.sh`, `verify-harness.sh`
- Produces: the environment itself — the emulated organization (`$ORG_LOGIN`), teams, three repos, the teammate account, the transferred lab repo

- [ ] **Step 1: Write `README.md`**

The file opens with the title and the training banner:

```
# Lab 00 — Provision the environment
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Scenario: *"You joined Northwind Trading this morning. IT gave you a GitHub account. The platform team handed you a repository and a wiki page nobody has updated since 2024. Get access to exactly the right things — no more, no less."*

Tasks:
1. Follow `curriculum/setup.md` sections 0–9. It is the runbook; this lab is the
   checkpoint at the end of it.
2. **Least-privilege drill.** `curriculum/setup.md` §4.1 *is* the drill: it grants
   the teammate `Triage` on `web-app` (they inherit `push` on the lab repository
   from `team-core`) and then has you attempt four actions **as the teammate** —
   (a) pushing a branch to the lab repo, (b) merging a pull request,
   (c) changing repository settings, (d) creating a branch in `web-app`. Work
   through that section, then write one paragraph in
   `docs/onboarding/01-first-week.md` recording what each permission level could
   and could not do, and what surprised you.
3. **Write `docs/onboarding/01-first-week.md`** — the guide you would hand the
   next joiner. It must cover: how to get access, what a team is, which
   repositories exist and who owns each, and how to get a change reviewed.
   End it with the `<!-- produced-by: Lab 00 — setup -->` footer, then **commit
   it and push it to `main`** — the verifier reads it from GitHub, not from
   your working tree.

Success criteria:
- `gh api "orgs/$ORG_LOGIN"` succeeds; three teams exist; the teammate is an
  org member and in `team-core`; the three sibling repos exist; the lab repo
  is owned by the org; `gh auth status` lists two accounts.
- `.github/ISSUE_TEMPLATE/config.yml` names your organization and contains no
  `{{ORG_LOGIN}}` placeholder.
- `docs/onboarding/01-first-week.md` is on `main` (the verifier reads it through
  the contents API), ends with the correct footer, and contains the word "team"
  at least three times.

What this solves: *Visibility* and *Enforceability* begin with permission
boundaries. Access is granted deliberately, per team, and is auditable — not
scattered across twelve direct invitations.

Enterprise reality: on GitHub Enterprise with Enterprise Managed Users this
whole step is IdP-driven. Provisioning, group mapping and deprovisioning happen
through your identity provider, and nobody has to remember to remove anyone.

Resume point: the commit SHA of `main` when you started this lab — `git rev-parse HEAD`, written out as the literal SHA.

- [ ] **Step 2: Write `hints.md`**

The file opens with the training banner:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Three levels:
1. *Level 1 — Where to start:* "Everything you need is in `curriculum/setup.md`. Do
   section 0 first — §0.0 resolves the names your environment uses (your
   organization and your teammate are both derived from your own account), and
   the transport fix in §0.1 stops a confusing failure later."
2. *Level 2 — The specific bit you are stuck on:* "The transfer command is
   `gh api --method POST repos/$GITHUB_USER/xghcollab/transfer -f new_owner=$ORG_LOGIN`,
   and afterwards your local `origin` still points at the old URL until you run
   `git remote set-url`."
3. *Level 3 — The check that will tell you you are done:* "Run
   `bash curriculum/labs/00-setup/verify.sh`. Any line that says FAIL names
   exactly what is missing."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# org_member <org-login> <user-login>
# Prints the user's login when they are a member of the org, and nothing when
# they are not. GET /orgs/{org}/members/{username} cannot be used here: it
# answers 204 No Content with an empty body for a confirmed member, so it never
# returns a membership object to read. The member list can, and it needs only
# the read:org scope the kit already has.
org_member() {
  api "orgs/$1/members?per_page=100" \
    --jq ".[] | select(.login==\"$2\") | .login" 2>/dev/null | head -1
}

# 1. The organization exists and this repo lives in it
check "organization ${ORG} exists" "$ORG" "$(api "orgs/${ORG}" --jq '.login')"

repo_owner="$(api "repos/${REPO_SLUG}" --jq '.owner.login')"
check "lab repo is owned by ${ORG}" "$ORG" "$repo_owner"

# 2. Three teams exist
for team in "$TEAM_CORE" "$TEAM_PLATFORM" "$TEAM_WEB"; do
  found="$(api "orgs/${ORG}/teams" --jq ".[] | select(.slug == \"${team}\") | .slug" 2>/dev/null | head -1)"
  check "team ${team} exists" "$team" "${found:-none}"
done

# 3. The teammate is an org member and in team-core
member="$(org_member "$ORG" "$TEACHME")"
check "teammate ${TEACHME} is a member of ${ORG}" "${TEACHME}" "$member"

team_member="$(api "orgs/${ORG}/teams/${TEAM_CORE}/memberships/${TEACHME}" --jq '.state' 2>/dev/null || echo none)"
check "teammate is in ${TEAM_CORE}" "active" "$team_member"

# 4. The sibling repositories exist
for r in "$REPO_API" "$REPO_SHARED" "$REPO_WEB_APP"; do
  found="$(api "repos/${r}" --jq '.full_name' 2>/dev/null || echo none)"
  check "repository ${r} exists" "$r" "${found:-none}"
done

# 5. Both gh accounts are configured
accounts="$(gh auth status 2>/dev/null | grep -c "Logged in to github.com" || true)"
if [ "${accounts:-0}" -ge 2 ]; then
  ok "two gh accounts are configured"
else
  bad "two gh accounts are configured" "2 or more" "${accounts:-0}"
fi

# 6. The issue-template config is personalised — no {{ORG_LOGIN}} placeholder left
template_body="$(api "repos/${REPO_SLUG}/contents/.github/ISSUE_TEMPLATE/config.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$template_body" ]; then
  ok "the issue-template config is on main"
  if grep -qF '{{ORG_LOGIN}}' <<< "$template_body"; then
    bad "the issue-template config names your organization" "no {{ORG_LOGIN}} placeholder left" "{{ORG_LOGIN}} still present"
  else
    ok "the issue-template config names your organization"
  fi
else
  bad "the issue-template config is on main" ".github/ISSUE_TEMPLATE/config.yml" "(not found on main)"
fi

# 7. The onboarding artifact is on main and carries a provenance footer
onboarding="docs/onboarding/01-first-week.md"
onboarding_body="$(api "repos/${REPO_SLUG}/contents/${onboarding}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$onboarding_body" ]; then
  ok "onboarding guide exists on main"
  if grep -qE '^<!-- produced-by: Lab 00 — setup -->$' <<< "$onboarding_body"; then
    ok "onboarding guide has a provenance footer"
  else
    bad "onboarding guide has a provenance footer" "<!-- produced-by: Lab 00 — setup -->" "(missing)"
  fi
  teams="$(grep -ci "team" <<< "$onboarding_body" || true)"
  if [ "${teams:-0}" -ge 3 ]; then
    ok "onboarding guide names the teams"
  else
    bad "onboarding guide names the teams" ">= 3 mentions" "${teams:-0}"
  fi
else
  bad "onboarding guide exists on main" "${onboarding}" "(not found on main)"
fi

finish "Lab 00"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/00-setup
git commit -m "docs: add Lab 00 - provision the environment"
```

---

### Task 4.2: Lab 01 — Issue → branch → pull request

**Files:**
- Create: `curriculum/labs/01-issue-to-pr/README.md`, `hints.md`, `verify.sh`
- (Lab content, not kit content: the lab's own artifacts — `src/application/exportReport.ts`,
  `docs/api/` — are produced by the *learner* during the lab.)

**Interfaces:**
- Consumes: `.github/ISSUE_TEMPLATE/feature_request.yml`, `.github/PULL_REQUEST_TEMPLATE.md`
- Produces: `src/application/exportReport.ts` extended with `exportOrderCsv`, `docs/api/orders-export.md`

- [ ] **Step 1: Write `README.md`**

The file opens with the title and the training banner:

```
# Lab 01 — Issue → branch → pull request
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Scenario: *"The product manager files issue 'Export order report as CSV'. Pick it up."*

Tasks:
1. Open an issue **from the template** — `gh issue create --repo "$REPO_SLUG" --template feature_request.yml`
   is not a thing; use the web UI, or
   `gh issue create --repo "$REPO_SLUG" --title ... --body ...` matching the
   template's fields. Every `gh` write names its target with
   `--repo "$REPO_SLUG"` — never rely on an inferred default. Then compare:
   what does the template force you to supply that a blank issue would not?
2. Label it `enhancement` and `lab:01`, assign it to yourself, and comment with
   your implementation plan. The label is `enhancement` because `feature` — the
   name the design spec originally used — is **not** one of GitHub's default
   labels, so it would have to be created before it could be applied;
   `enhancement` ships by default.
3. Create the branch: `git switch -c feat/42-export-report` (use the issue number
   in the branch name).
4. Implement the export:
   - Extend `src/application/exportReport.ts` with
     `exportOrderCsv(orders: Order[], filter?: { placedFrom?: string; placedTo?: string }): string`
     that filters orders by `placedAt` and emits the same CSV shape as `toCsv`.
   - **Add the following, deliberately**: an `any` in the public signature, and
     leave the existing `toCsv` cell quoting as it is.
   - Add tests for the filtering and for the row shape. Do **not** write a test
     for cell quoting — you have not implemented it yet, and Lab 11 is where that
     gap becomes visible.
5. Commit with a Conventional Commit message. It will be enforced twice before
   you are done: by `commitlint` in CI from Lab 06, and by the platform itself
   from Lab 05 via a commit-message ruleset. Anticipate it.
6. Push, open the PR from the template
   (`gh pr create --repo "$REPO_SLUG" --base main --head feat/42-export-report --title "[Lab 01] Export order report as CSV" --body-file ...`),
   reference the issue with `Fixes #<n>`. Title it
   `[Lab 01] Export order report as CSV` — the `pr-title` workflow enforces
   this format.
7. Merge it. The export's API doc (`docs/api/orders-export.md`, with its
   `<!-- produced-by: Lab 01 — issue-to-pr -->` footer) rides along in the PR,
   so it lands on `main` when the PR merges.

Success criteria: an issue exists labelled `lab:01` and `enhancement`; a merged
PR closed it via `Fixes`; `src/application/exportReport.ts` exports
`exportOrderCsv`; `docs/api/orders-export.md` is on `main` with a
`produced-by: Lab 01` footer.

What this solves: *Visibility.* One canonical entry point per unit of work; the
link from requirement → code → closure is machine-followable, which is what
makes Lab 12's audit possible.

Enterprise reality: on GHE, the PR body auto-fills from the template, branch
names are validated against a naming convention, and required issue links can
be *enforced* rather than conventional.

Resume point: the commit SHA of `main` when you started this lab — `git rev-parse HEAD` run before you branched, written out as the literal SHA.

- [ ] **Step 2: Write `hints.md`**

The file opens with the training banner:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

1. "Start with `gh issue list --repo "$REPO_SLUG" --label enhancement`. The
   template fields are the acceptance criteria — write them before you write
   code."
2. "The PR must be titled `[Lab 01] Export order report as CSV` or the `pr-title`
   check fails and you will not be able to merge.
   `gh pr create --repo "$REPO_SLUG" --title ... --body-file ...`."
3. "`gh issue view <n> --repo "$REPO_SLUG" --json state,closedByPullRequestsReferences`
   shows you exactly which PR closed the issue."

- [ ] **Step 3: Write `verify.sh`**

```bash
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
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/01-issue-to-pr
git commit -m "docs: add Lab 01 - issue to branch to pull request"
```

---

### Task 4.3: Lab 02 — Triage and discuss

**Files:** `curriculum/labs/02-triage-and-discuss/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `.github/ISSUE_TEMPLATE/bug_report.yml`, `docs/adr/README.md` (the ADR template and its index)
- Produces: `docs/adr/ADR-0001-export-status-transport.md`, milestone `v1.4`, a label taxonomy

- [ ] **Step 1: Write `README.md`**

The file opens with the title and the training banner:

```
# Lab 02 — Triage and discuss
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Scenario: *"Support escalated five issues overnight. One of them is a design question
nobody has agreed on yet. The PM wants a 'what are we doing about X' thread that
is not a task."*

**Step 0 — seed the support queue.** Nothing has filed these five issues yet, so
the lab starts by creating them. First create the labels the taxonomy needs and
the one extra label that marks the seeded five — every `gh` write names its
target:

```bash
gh label create "support:" --repo "$REPO_SLUG" --description "Support issues seeded for Lab 02" --color "B60205" 2>/dev/null || true
```

(`bug`, `duplicate` and `enhancement` ship by default; `needs-repro`, `P1`,
`P2`, `P3` and `good-first-issue` have to be created with `gh label create
<name> --repo "$REPO_SLUG"`.)

Then create the five issues from the bug-report form
(`.github/ISSUE_TEMPLATE/bug_report.yml`), each labelled `support:`, one for
each of these five situations:

| # | The issue | Its shape |
|---|---|---|
| 1 | Export report returns an empty CSV for orders placed today | the **canonical** report |
| 2 | Export report returns an empty CSV for orders placed today (a second report of the same thing) | a **duplicate** of #1 |
| 3 | The export screen shows a spinner forever, with no log line | needs a **repro** |
| 4 | Checkout returns HTTP 500 for every customer since 09:00 | **P1** |
| 5 | The export screen uses a slightly different font from the rest of the app | **P3** |

```bash
gh issue create --repo "$REPO_SLUG" --title "Export report returns an empty CSV for orders placed today" --body "..." --label "support:"
```

Repeat for the other four. The `support:` label is what the verifier counts —
it tells it which five issues to count, so the count stays meaningful after the
lab adds issues of its own.

Tasks:
1. **Discussion first.** Discussions were already enabled in Lab 00
   (`curriculum/setup.md` §5) — confirm it with
   `gh api "repos/$REPO_SLUG" --jq .has_discussions`, and if it says `false`,
   enable it with
   `gh api --method PATCH repos/$REPO_SLUG -F has_discussions=true`. Create the
   *RFC* category if the default set does not have one (**Settings →
   Discussions → Categories**), then open a Discussion in it: *"Polling vs SSE
   for export status?"*. Post a reply. Note what you **cannot** do: assign it,
   give it a due date, close it.
2. **Contrast with an issue.** Open a second item as an issue and list the
   structural differences: assignee, milestone, state reason, `Fixes #` linking,
   automatic closure on merge.
3. **Triage the five support issues.** Use
   `gh issue list --repo "$REPO_SLUG" --label "support:"` to work through the
   five you seeded. Apply a taxonomy — `bug`, `P1`/`P2`/`P3`,
   `needs-repro`, `duplicate`, `good-first-issue`
   (`gh issue edit <n> --repo "$REPO_SLUG" --add-label "P1"` adds one). Note
   which of these GitHub ships by default and which you had to create. Then find
   the duplicate (issues #1 and #2) and close it by label plus a comment
   referencing the canonical issue.
4. **Milestone.** Create `v1.4` with a due date. Attach the issues that belong
   to this release. Read the milestone's closed/total rollup. Note what happens
   to items past the due date.
5. **Produce the artifact.** Write `docs/adr/ADR-0001-export-status-transport.md`
   recording the Discussion's outcome: context, decision, consequences,
   alternatives considered. Follow the template in `docs/adr/README.md`, and
   add the new ADR to the index table in that file. End with the
   `<!-- produced-by: Lab 02 — triage-and-discuss -->` footer, then commit it
   and push it to `main` — the verifier reads it from GitHub, not from your
   working tree.

Success criteria: Discussions enabled; an RFC discussion exists with at least
one reply; the five `support:`-labelled issues carry taxonomy labels; milestone
`v1.4` exists with a due date and at least one attached issue; the ADR is on
`main` with a correct footer and the four sections the template asks for.

What this solves: *Visibility + Traceability.* Open-ended questions do not
belong in the task list, and decisions must outlive the chat window.

Enterprise reality: GHE adds org-level Discussions — one forum across every
repository, which is the "decision archive" pattern — plus per-repo categories.

Resume point: the commit SHA of `main` when you started this lab — `git rev-parse HEAD`, written out as the literal SHA.

- [ ] **Step 2: Write `hints.md`**

The file opens with the training banner:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

1. "`gh api --method PATCH repos/$REPO_SLUG -F has_discussions=true` — then
   refresh the Issues tab; the Discussions tab appears next to Issues."
2. "A milestone is created with `gh api --method POST repos/$REPO_SLUG/milestones
   -f title=v1.4 -f due_on=2026-12-31`. Attach with
   `-f issue_numbers[]=1`."
3. "`gh issue list --repo "$REPO_SLUG" --label 'needs-repro' --state open`
   finds the triage queue.
   `gh issue edit <n> --repo "$REPO_SLUG" --add-label 'P1'` adds a label."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Discussions are enabled
has_discussions="$(api "repos/${REPO_SLUG}" --jq '.has_discussions')"
check "discussions are enabled" "true" "$has_discussions"

# 2. An RFC discussion exists, with at least one reply
rfc_replies="$(api graphql -f query='
  query($owner:String!,$repo:String!){
    repository(owner:$owner,name:$repo){ discussions(first:50){ nodes{ title category{ name } comments { totalCount } } } }
  }' -F owner="$ORG" -F repo="$REPO" --jq '[.data.repository.discussions.nodes[] | select(.category.name == "RFC")] | map(.comments.totalCount) | (max // 0)' 2>/dev/null || echo 0)"
if [ "${rfc_replies:-0}" -ge 1 ]; then
  ok "an RFC discussion exists with at least one reply"
else
  bad "an RFC discussion exists with at least one reply" ">= 1 reply on an RFC discussion" "${rfc_replies:-0}"
fi

# 3. The taxonomy labels exist
for lbl in bug P1 needs-repro duplicate; do
  found="$(api "repos/${REPO_SLUG}/labels" --jq ".[] | select(.name == \"${lbl}\") | .name" 2>/dev/null | head -1)"
  check "label ${lbl} exists" "$lbl" "${found:-none}"
done

# 4. The five seeded issues carry taxonomy labels
#    Count only issues carrying the "support:" label Step 0 applied, so the
#    count means "the five seeded issues were triaged" rather than "this
#    repository has five labelled issues". Pull requests are excluded too: the
#    REST "issues" endpoint returns PRs as well.
labelled="$(api "repos/${REPO_SLUG}/issues?state=all&per_page=100" \
  | jq '[.[] | select(has("pull_request") | not) | select(((.labels | map(.name) | map(select(. == "bug" or . == "P1" or . == "P2" or . == "P3" or . == "needs-repro" or . == "duplicate" or . == "good-first-issue"))) | length) > 0) | select((.labels | map(.name) | any(. == "support:")))] | length')"
if [ "${labelled:-0}" -ge 5 ]; then
  ok "the five seeded issues are triaged"
else
  bad "the five seeded issues are triaged" ">= 5" "${labelled:-0}"
fi

# 5. Milestone v1.4 exists with a due date and at least one attached issue
ms="$(api "repos/${REPO_SLUG}/milestones" --jq '.[] | select(.title == "v1.4") | [.due_on, (.open_issues + .closed_issues)] | @tsv' 2>/dev/null | head -1)"
due="$(printf '%s' "$ms" | cut -f1)"
attached="$(printf '%s' "$ms" | cut -f2)"
if [ -n "$ms" ]; then
  ok "milestone v1.4 exists"
  if [ "$due" != "null" ] && [ -n "$due" ]; then
    ok "milestone v1.4 has a due date"
  else
    bad "milestone v1.4 has a due date" "a date" "(none)"
  fi
  if [ "${attached:-0}" -ge 1 ]; then
    ok "milestone v1.4 has issues attached"
  else
    bad "milestone v1.4 has issues attached" ">= 1" "${attached:-0}"
  fi
else
  bad "milestone v1.4 exists" "v1.4" "(none found)"
fi

# 6. The ADR is on main, with the right footer and sections
adr="docs/adr/ADR-0001-export-status-transport.md"
adr_body="$(api "repos/${REPO_SLUG}/contents/${adr}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$adr_body" ]; then
  ok "the ADR exists on main"
  if grep -qE '^<!-- produced-by: Lab 02 — triage-and-discuss -->$' <<< "$adr_body"; then
    ok "the ADR has a provenance footer"
  else
    bad "the ADR has a provenance footer" "<!-- produced-by: Lab 02 — triage-and-discuss -->" "(missing)"
  fi
  for section in Context Decision Consequences "Alternatives considered"; do
    if grep -qi "^## ${section}" <<< "$adr_body"; then
      ok "the ADR has a '${section}' section"
    else
      bad "the ADR has a '${section}' section" "## ${section}" "(missing)"
    fi
  done
else
  bad "the ADR exists on main" "$adr" "(not found on main)"
fi

finish "Lab 02"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/02-triage-and-discuss
git commit -m "docs: add Lab 02 - triage and discuss"
```

---

### Task 4.4: Lab 03 — The iteration board

**Files:** `curriculum/labs/03-iteration-board/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `gh` with the `project` scope (see `curriculum/setup.md` §0.3)
- Produces: a Projects v2 board named `Northwind — Sprint 1` with `Status`, `Iteration` and `Estimate` fields, and at least one card moved to `Done` by the board's own automation

- [ ] **Step 1: Write `README.md`**

The file opens with the title and the training banner:

```
# Lab 03 — The iteration board
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Scenario: *"Sprint planning. The lead wants one board spanning the team's work,
visible without asking anyone."*

Tasks:
1. Refresh the token scope if needed: `gh auth refresh -s project`. Then
   `gh project list --owner "$ORG"` must work.
2. Create a board **under the organization**, not under your personal account:
   `gh project create --owner "$ORG" --title "Northwind — Sprint 1"`. An
   org-owned board is the org-level-Projects story this lab tells — and it is
   the one `reset.sh` can delete.
3. Add the Lab 01 and Lab 02 issues and PRs — first by hand in the web UI, then
   via the CLI. The item is identified by its **URL**; the positional argument
   is the *project* number:
   `gh project item-add <project-number> --owner "$ORG" --url "https://github.com/${REPO_SLUG}/issues/<n>"`.
4. Add the fields:
   - `Status` — single select: `Todo`, `In Progress`, `In Review`, `Done`.
     Projects v2 already has a built-in **Status** field, so do not create a
     second one — either **edit the built-in field in the web UI** and add the
     `In Review` option, or create a distinctly-named field instead:
     `gh project field-create <project-number> --owner "$ORG" --name Stage --data-type SINGLE_SELECT --single-select-options "Todo,In Progress,In Review,Done"`.
   - `Iteration` — an iteration field with dates for two sprints. **The CLI
     cannot create this field**: `field-create --data-type` accepts only
     `TEXT`, `SINGLE_SELECT`, `DATE` and `NUMBER`. Add it from the
     project's **Add field** menu in the web UI.
   - `Estimate` — a number field:
     `gh project field-create <project-number> --owner "$ORG" --name Estimate --data-type NUMBER`.
5. Move items between iterations; set the second iteration's dates to a sprint.
6. Build a **view** filtered to `Iteration = Sprint 1 AND Status ≠ Done`, sorted
   by `Estimate`. Note that views are configured in the web UI, not the CLI.
7. **Automate the status transition.** A board you update by hand is a
   spreadsheet with extra steps. Open the project's **Workflows** menu
   (⋯ → **Workflows**). GitHub switched two workflows on when the board was
   created, and they are already running:

   | Workflow | Trigger | What it does |
   |---|---|---|
   | **Item closed** | an issue or pull request in the project is closed | sets `Status` to `Done` |
   | **Pull request merged** | a pull request in the project is merged | sets `Status` to `Done` |

   The workflows move the **built-in `Status` field**. If you took the
   `Stage` route in task 4, the built-in `Status` is still on the card —
   watch that one move.

   **Make one fire.** Open a throwaway issue — *"Automation demo"* — add it to
   the board, and then close it. Do **not** drag the card: watch `Status`
   change to `Done` by itself. That is the automation doing your job, and it
   is the thing a board is for.

   **Then look at where a team would change it.** Open **Workflows → Item
   closed → Edit** and see what the workflow lets you configure — the
   `Status` value it sets. If it offers a different option, point it at
   `In Review` and save it; the next item you close lands in `In Review`
   instead of `Done`. That single setting is where a team encodes what
   "finished" means to them.

   The merge-triggered workflow behaves the same way: put a pull request on
   the board *before* you merge it, and the card moves on the merge. The
   third route — a workflow you write that calls the Projects GraphQL API —
   is Lab 06's material. `gh project` has no REST endpoint, so anything you
   write there will be GraphQL.
8. Save the board URL. Note that it is per-project, not per-repository.

Success criteria: the project exists under the organization; it has a
single-select field carrying the four options (`Status`, edited in the web UI,
or the `Stage` field you created), an `Iteration` field, and an `Estimate`
field; at least one item is on the board; and at least one card carries
`Status` = `Done`, put there by the workflow rather than by your hand.

What this solves: *Visibility.* "Who is doing what, by when" without asking in
standup — and the board is *derived* from issues and PRs, so it cannot drift out
of sync the way a spreadsheet does.

Enterprise reality: GHE adds **organization-level** Projects that aggregate
across every repository in the organization — the actual answer to "our four
teams each have their own board".

Resume point: the commit SHA of `main` when you started this lab — `git rev-parse HEAD`, written out as the literal SHA.

- [ ] **Step 2: Write `hints.md`**

The file opens with the training banner:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

1. "`gh auth refresh -s project` opens a browser window; approve the extra
   scopes there. It is not a no-op — without it every `gh project` command
   fails with `missing required scopes [read:project]`."
2. "The item is identified by its **URL**, not by its issue number:
   `gh project item-add <project-number> --owner "$ORG" --url "https://github.com/${REPO_SLUG}/issues/<n>"`.
   The positional argument is the *project* number — check `gh project list`
   for it."
3. "`gh project field-list <number> --owner "$ORG" --format json` shows the field
   IDs you need for `item-edit --field-id`, and the options of the built-in
   `Status` field — that is the field to edit in the web UI if you want to add
   `In Review`."
4. "The automation is already on. Open the project's ⋮ menu → **Workflows**:
   GitHub switches on **Item closed** and **Pull request merged** when a board
   is created, and both set `Status` to `Done`. You do not have to configure
   anything — you have to *watch* it: add an issue to the board, close the
   issue, and the card moves on its own. The verifier reads the card's status
   back off the board, so it sees the same thing you do."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

projects_json="$(gh project list --owner "$ORG" --format json 2>/dev/null || echo '{"projects":[]}')"

proj_num="$(printf '%s' "$projects_json" | jq -r '.projects[]? | select(.title | startswith("Northwind")) | .number' | head -1)"

if [ -z "$proj_num" ]; then
  bad "a project titled 'Northwind ...' exists" "one project" "(none found)"
  finish "Lab 03"
  exit 1
fi
ok "a project titled 'Northwind ...' exists (number ${proj_num})"

fields_json="$(gh project field-list "$proj_num" --owner "$ORG" --format json 2>/dev/null || echo '{"fields":[]}')"

for fld in Status Iteration Estimate; do
  found="$(printf '%s' "$fields_json" | jq -r --arg f "$fld" '.fields[]? | select(.name == $f) | .name' | head -1)"
  check "field '${fld}' exists" "$fld" "${found:-none}"
done

# The Iteration field must really be an iteration field, and Estimate a number
# field — match on the type as well as the name, so a field with the right
# name and the wrong type cannot pass.
iteration_field="$(printf '%s' "$fields_json" | jq -r '.fields[]? | select(.name == "Iteration" and ((.type // "") | test("iteration"; "i"))) | .name' | head -1)"
check "field 'Iteration' is an iteration field" "Iteration" "${iteration_field:-none}"

estimate_field="$(printf '%s' "$fields_json" | jq -r '.fields[]? | select(.name == "Estimate" and ((.type // "") | test("number"; "i"))) | .name' | head -1)"
check "field 'Estimate' is a number field" "Estimate" "${estimate_field:-none}"

# The single-select field carries the four options: either the built-in
# "Status" field, edited in the web UI, or a distinctly-named field such as
# "Stage" created with --single-select-options.
status_options="$(printf '%s' "$fields_json" | jq -r '[.fields[]? | select(((.type // "") | test("single.?select"; "i"))) | select(.name == "Status" or .name == "Stage") | (.options // .singleSelectOptions // [])[]?.name] | unique | sort | join(",")')"
for opt in "Done" "In Progress" "In Review" "Todo"; do
  case ",${status_options}," in
    *",${opt},"*) ok "the status field has the option '${opt}'" ;;
    *)             bad "the status field has the option '${opt}'" "${opt}" "${status_options:-none}" ;;
  esac
done

items="$(gh project item-list "$proj_num" --owner "$ORG" --format json 2>/dev/null || echo '{"items":[]}')"
item_count="$(printf '%s' "$items" | jq -r '.items | length')"
if [ "${item_count:-0}" -ge 1 ]; then
  ok "the board has at least one item"
else
  bad "the board has at least one item" ">= 1" "${item_count:-0}"
fi

# The board's own automation must have moved a card: GitHub enables the
# built-in "Item closed" workflow when a project is created, and it sets the
# built-in Status field to Done when an issue in the project is closed. The
# JSON key is the field name in camelCase, so "Status" becomes "status".
done_cards="$(printf '%s' "$items" | jq -r '[.items[]? | select(((.status // "") | ascii_downcase) == "done")] | length')"
if [ "${done_cards:-0}" -ge 1 ]; then
  ok "a card was moved to Done by the board's automation"
else
  bad "a card was moved to Done by the board's automation" ">= 1 card with Status = Done" "${done_cards:-0}"
fi

finish "Lab 03"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/03-iteration-board
git commit -m "docs: add Lab 03 - the iteration board"
```

---

### Task 4.5: Lab 04 — Code review, both sides

**Files:** `curriculum/labs/04-code-review/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: the teammate account from `env.sh` (`$TEACHME`)
- Produces: a PR with a `CHANGES_REQUESTED` review and an `APPROVED` review; `docs/runbooks/review-policy.md`

- [ ] **Step 1: Write `README.md`**

The file opens with the title and the training banner:

```
# Lab 04 — Code review, both sides
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

Scenario: *"You merged Lab 01's pull request. Open the follow-up PR, review it
properly — then take the other seat and review theirs."*

Tasks:
1. **Open a follow-up pull request.** Lab 01 merged its pull request, so that
   PR is closed and can no longer be reviewed or merged — `gh pr review` and
   `gh pr merge` both refuse it ("Pull request is not open"). Push the
   follow-up commit onto the **Lab 01 branch** (`feat/42-export-report`) and
   open a **new** pull request from it. This is the PR you will review:

   ```bash
   gh pr create --repo "$REPO_SLUG" --base main --head feat/42-export-report \
     --title "[Lab 04] Fix the tax rounding"
   ```

2. **You are the author.** The follow-up commit introduces a tax-rounding bug:
   change `Math.round(...)` to `Math.floor(...)` in `src/domain/tax.ts`.
   Push it to `feat/42-export-report` before you open the PR above.
3. **You are the reviewer.** Switch accounts:
   `gh auth switch --user $TEACHME`, or run the single command as the teammate
   with `GH_TOKEN="$(gh auth token --user $TEACHME)"`.
   Read the diff (`gh pr diff --repo "$REPO_SLUG"`,
   `gh pr view <n> --repo "$REPO_SLUG"`). Leave an **inline review comment
   on the exact line** — the web UI, or
   `gh api --method POST repos/$REPO_SLUG/pulls/<n>/comments -f body=... -f commit_id=... -f path=src/domain/tax.ts -f line=<n> -F side=RIGHT`.
   Then submit a review:
   `gh pr review <n> --repo "$REPO_SLUG" --request-changes --body "..."`.
4. **The author responds.** Switch back. Reply in the thread. Push a fix commit
   that restores correct rounding, and add a test that fails without the fix.
5. **The reviewer approves.** `gh pr review <n> --repo "$REPO_SLUG" --approve`. Watch
   the merge button transition. Merge with `gh pr merge <n> --repo "$REPO_SLUG"`.
6. **Learn the rule.** Try `gh pr review <n> --repo "$REPO_SLUG" --approve` as the
   author. GitHub rejects it. Read the error and explain, in one sentence, why
   the platform enforces this and what it implies for a team of one.
7. **Learn the escape hatch.** On the **classic branch protection** Lab 00 set
   up, `gh pr merge <n> --repo "$REPO_SLUG" --admin` is **allowed**, and the
   bypass is recorded — you will hunt for it in Lab 12. Remember the difference
   Lab 05 shows you: once the classic protection is replaced by a *ruleset*,
   the same command is **rejected**, because a ruleset applies to administrators
   too, and the only exemptions are the actors listed in `bypass_actors`. Use
   this on a throwaway PR, not on the Lab 04 PR.
8. **Produce the artifact.** Write `docs/runbooks/review-policy.md`: who reviews
   what, what "request changes" obliges the author to do, and who may bypass the
   gate. End with the `<!-- produced-by: Lab 04 — code-review -->` footer, then
   commit it and push it to `main` — the verifier reads it from GitHub, not
   from your working tree.

Success criteria: a merged PR exists with at least one `CHANGES_REQUESTED`
review followed by an `APPROVED` review from the teammate;
`docs/runbooks/review-policy.md` is on `main` with a correct footer.

What this solves: *Enforceability.* Review becomes a gate with a state machine,
not a favour someone waves through because they are senior or in a hurry.

Enterprise reality: GHE adds required reviewers per path, dismiss-stale-
reviews-on-push, and a **merge queue** that re-tests each PR against the
current `main` before merging it. The merge queue is the most important
Enterprise-only feature here: it fixes "the PR was green when it was opened,
but `main` moved underneath it."

Resume point: the commit SHA of `main` when you started this lab — `git rev-parse HEAD`, written out as the literal SHA.

- [ ] **Step 2: Write `hints.md`**

The file opens with the training banner:

```
> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
```

1. "`gh api --method POST repos/$REPO_SLUG/pulls/<n>/comments` needs `commit_id`,
   `path`, `line` and `side`. Get the commit id from
   `gh pr view <n> --repo "$REPO_SLUG" --json headRefOid --jq .headRefOid`."
2. "`gh auth switch --user $TEACHME` changes the active account for every
   later `gh` call. `gh auth switch --user "$GITHUB_USER"` switches back. For one
   command only: `GH_TOKEN=\"$(gh auth token --user $TEACHME)\" gh pr review <n> --repo "$REPO_SLUG" --approve`."
3. "If `gh pr review --approve` reports that you cannot approve your own pull
   request, that is the answer to task 6 — you are still signed in as the
   author. Switch accounts."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# Find a merged PR that has both a CHANGES_REQUESTED and an APPROVED review
prs="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r '.[] | select(.merged_at != null) | .number')"

found_both=""
found_teammate=""
for pr in $prs; do
  states="$(api "repos/${REPO_SLUG}/pulls/${pr}/reviews" | jq -r '.[].state' | sort -u | tr '\n' ',')"
  # Test the two states independently. The states are sorted alphabetically, so
  # the string reads "APPROVED,CHANGES_REQUESTED" — an ordered glob
  # (*CHANGES_REQUESTED*APPROVED*) can never match it.
  has_cr=0
  has_ap=0
  case "$states" in *CHANGES_REQUESTED*) has_cr=1 ;; esac
  case "$states" in *APPROVED*) has_ap=1 ;; esac
  if [ "$has_cr" -eq 1 ] && [ "$has_ap" -eq 1 ]; then
    found_both="$pr"
  fi
  if api "repos/${REPO_SLUG}/pulls/${pr}/reviews" | jq -e --arg u "$TEACHME" '.[] | select(.user.login == $u and .state == "APPROVED")' >/dev/null 2>&1; then
    found_teammate="$pr"
  fi
done

if [ -n "$found_both" ]; then
  ok "a PR exists with both CHANGES_REQUESTED and APPROVED reviews (#${found_both})"
else
  bad "a PR exists with both CHANGES_REQUESTED and APPROVED reviews" "one such PR" "(none found)"
fi

if [ -n "$found_teammate" ]; then
  ok "the teammate ${TEACHME} approved a PR (#${found_teammate})"
else
  bad "the teammate ${TEACHME} approved a PR" "an approval from ${TEACHME}" "(none found)"
fi

# The runbook is on main
policy="docs/runbooks/review-policy.md"
policy_body="$(api "repos/${REPO_SLUG}/contents/${policy}?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$policy_body" ]; then
  ok "docs/runbooks/review-policy.md exists on main"
  if grep -qE '^<!-- produced-by: Lab 04 — code-review -->$' <<< "$policy_body"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 04 — code-review -->" "(missing)"
  fi
else
  bad "docs/runbooks/review-policy.md exists on main" "$policy" "(not found on main)"
fi

finish "Lab 04"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/04-code-review
git commit -m "docs: add Lab 04 - code review from both sides"
```

---

### Task 4.6: Lab 05 — Make the rules real

**Files:** `curriculum/labs/05-branch-rules/{README.md,hints.md,verify.sh}`
- Plus the *learner-created* artifact referenced by the lab:
  `.github/rulesets/main.json`, `.github/rulesets/hotfix.json`

**Interfaces:**
- Consumes: `gh api` rulesets and branch-protection endpoints
- Produces: `.github/rulesets/main.json`, `.github/rulesets/hotfix.json`, `.github/rulesets/main-branch-protection.json`, `curriculum/scripts/apply-rulesets.sh`, `docs/runbooks/branch-policy.md`

- [ ] **Step 1: Write `README.md`**

Scenario: *"A senior engineer pushed straight to `main` last night and broke the
build. Make that impossible."*

Tasks:
1. Write `.github/rulesets/main.json` — a **ruleset as code**:

```json
{
  "name": "main-protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 1,
        "required_review_thread_resolution": true,
        "require_last_push_approval": true
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "required_status_checks": [
          { "context": "verify" },
          { "context": "pr-title" }
        ]
      }
    },
    {
      "type": "commit_message_pattern",
      "parameters": {
        "name": "conventional-commits",
        "negate": false,
        "operator": "regex",
        "pattern": "^(feat|fix|refs|docs|test|chore|perf|ci)(\\(.+\\))?: .{1,72}$"
      }
    }
  ]
}
```

   Version it in git: the policy is reviewable like any other artifact.
   Apply it:
   `gh api --method POST repos/$REPO_SLUG/rulesets --input .github/rulesets/main.json`.
   If the API rejects `required_review_thread_resolution` or `require_last_push_approval`,
   remove that one key and note the rejection in your runbook — API shapes change.

2. **Test each wall.**
   - `git push origin main` → rejected. Read the error; note the bypass hint.
   - Attempt `git push --force origin main` → rejected by the
     `non_fast_forward` rule. (Attempt it on a scratch branch or in a
     throwaway clone; do not run it against the lab repository.)
   - Delete a merged branch → rejected — but only for the branches this
     ruleset targets. The `deletion` rule is scoped to them, so deleting a
     *feature* branch is blocked by neither this ruleset nor branch
     protection. To delete the feature branch on merge, turn on the repository
     setting instead:
     `gh api --method PATCH repos/$REPO_SLUG -F delete_branch_on_merge=true`.
   - `gh pr merge <n> --admin` → **still rejected.** A ruleset applies to
     administrators too — there is no admin bypass on a ruleset. The only
     exemptions are the actors you list in `bypass_actors`, and that list is
     empty right now. Note the difference from classic branch protection,
     which has an "include administrators" toggle: there, `--admin` *would*
     bypass the gate, and the bypass would be recorded in the audit log.
   - Push a commit whose message does not match the pattern → rejected.

3. **Restrict who can push.** Rulesets cannot express "only these actors may
   push", so use branch protection for that:
   ```bash
   gh api --method PUT repos/$REPO_SLUG/branches/main/protection \
     --input .github/rulesets/main-branch-protection.json
   ```
   with:
   ```json
   {
     "required_status_checks": null,
     "enforce_admins": false,
     "required_pull_request_reviews": null,
     "restrictions": { "users": [], "teams": ["team-platform"], "apps": [] },
     "required_linear_history": false,
     "allow_force_pushes": false,
     "allow_deletions": false,
     "required_conversation_resolution": false
   }
   ```
   Then try to push as the teammate (who is in `team-core` only) → rejected.
   **Notice why this works at all:** push restrictions work in public repos
   owned by a *GitHub Free organization*. A personal-account repo on the Free
   plan cannot do this. The org transfer in Lab 00 is what unlocked it.

4. **Bypass lists.** Add the teammate (`$TEACHME`) to the `main` ruleset's
   `bypass_actors`, then exercise the bypass. Note the docs rule: *actors may
   only be added to bypass lists when the repository belongs to an
   organization*. Again, only possible because the repo is in the org. **Every
   bypass is recorded** — Lab 12 will prove it.

5. **The aggregation rule — the trap that costs you a 23:40 incident.** Create
   `.github/rulesets/hotfix.json` targeting `hotfix/**` with looser settings:
   ```json
   {
     "name": "hotfix-track",
     "target": "branch",
     "enforcement": "active",
     "conditions": { "ref_name": { "include": ["refs/heads/hotfix/**"], "exclude": [] } },
     "rules": [{ "type": "non_fast_forward" }]
   }
   ```
   **Predict, then verify**, what happens to a PR from `hotfix/x` → `main`:
   > A ruleset targeting `hotfix/**` governs pushes to the hotfix branch and PRs
   > **into** hotfix branches. It does **not** relax the rules on `main`.
   > Rulesets have no priority: all applicable rules aggregate, and **the most
   > restrictive wins**. A looser ruleset can never relax a stricter one.
   Lab 09 opens this exact trap at 23:40.

6. **See the Enterprise wall.** Try to create an org-wide ruleset:
   `gh api --method POST orgs/$ORG/rulesets --input .github/rulesets/main.json`.
   Read the refusal. Org-wide rulesets are a Team/Enterprise feature. Then
   demonstrate the pattern the Enterprise feature automates: one ruleset JSON,
   applied to every repository by a script. Write `curriculum/scripts/apply-rulesets.sh`
   that takes a ruleset file and a list of repositories and applies it to each.

7. **Contrast with branch protection.** Read what rulesets do that branch
   protection cannot: pattern matching with `fnmatch`, multiple rulesets applying
   to the same branch simultaneously, commit-metadata rules, and tiering
   enforcement on/off without deleting the ruleset. (Only *one* branch protection
   rule can apply at a time — that restriction does not apply to rulesets.)

8. **Produce the artifact.** Write `docs/runbooks/branch-policy.md`: what the
   rules are, why they exist, who may bypass them, and how to request an
   exception. End with `<!-- produced-by: Lab 05 — branch-rules -->`.

Success criteria: two rulesets exist (one targeting the default branch, one
targeting `hotfix/**`); the default-branch ruleset has a `pull_request` rule, a
`required_status_checks` rule and a `commit_message_pattern` rule; branch
protection restricts pushes to `team-platform`; `curriculum/scripts/apply-rulesets.sh`
exists; `docs/runbooks/branch-policy.md` exists with a correct footer.

What this solves: *Enforceability.* "Don't push to `main`" stops being a
convention that breaks under deadline pressure and becomes a platform rule that
holds for everyone equally.

Enterprise reality: on GHE, org-wide rulesets can be made **required**, so a
critical repository cannot opt out. That is the platform-level "you cannot
leave this policy behind".

- [ ] **Step 2: Write `hints.md`**

1. "`gh api --method POST repos/$REPO_SLUG/rulesets --input <file>` — the body
   is the file contents verbatim, no wrapper. Use `--jq '.id'` to find what you
   created and `gh api --method DELETE repos/$REPO_SLUG/rulesets/<id>` to remove it."
2. "If `git push origin main` is *not* rejected, the ruleset did not apply. Check
   `gh api repos/$REPO_SLUG/rulesets --jq '.[] | {name,enforcement,conditions}'`
   — `enforcement` must be `active` and the condition must include
   `~DEFAULT_BRANCH`."
3. "The bypass list lives in the ruleset body:
   `\"bypass_actors\": [{\"actor_id\": <user id>, \"actor_type\": \"User\", \"bypass_mode\": \"pull_request\"}]`.
   Get the user's id from `gh api users/$TEACHME --jq .id`. Use `User`, not
   `Team`: a team bypass grants the whole team direct push, which would
   defeat the 'push to main → rejected' wall you are about to hit. Use
   `bypass_mode: pull_request` so the bypass is a recorded merge rather than a
   direct push."
4. "Changing a ruleset is a read-modify-write, not a patch. `PUT
   repos/$REPO_SLUG/rulesets/<id>` replaces the *whole* body, so fetch it
   first: `gh api repos/$REPO_SLUG/rulesets/<id> > current.json`, edit
   current.json, then `gh api --method PUT repos/$REPO_SLUG/rulesets/<id>
   --input current.json`. Sending only the part you changed silently drops
   the rules you did not mention."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

rulesets="$(api "repos/${REPO_SLUG}/rulesets")"

main_targets="$(printf '%s' "$rulesets" | jq -r '[.[] | select(.target == "branch") | select((.conditions.ref_name.include // []) | any(. == "refs/heads/main" or . == "~DEFAULT_BRANCH"))] | length' 2>/dev/null)"
hotfix_targets="$(printf '%s' "$rulesets" | jq -r '[.[] | select(.target == "branch") | select((.conditions.ref_name.include // []) | any(. == "hotfix/**"))] | length' 2>/dev/null)"
if [ "${main_targets:-0}" -ge 1 ] && [ "${hotfix_targets:-0}" -ge 1 ]; then
  ok "a ruleset targets the default branch and one targets hotfix/**"
else
  bad "rulesets target the default branch and hotfix/**" ">= 1 each" "main=${main_targets:-0} hotfix=${hotfix_targets:-0}"
fi

# A ruleset targeting the default branch (either literal or the ~DEFAULT_BRANCH alias)
main_rs="$(printf '%s' "$rulesets" | jq -r '
  [ .[]
    | select(.target == "branch")
    | select((.conditions.ref_name.include // []) | any(. == "refs/heads/main" or . == "~DEFAULT_BRANCH"))
  ] | .[0].id // empty')"

if [ -n "$main_rs" ]; then
  ok "a ruleset targets the default branch (id ${main_rs})"

  rs_body="$(api "repos/${REPO_SLUG}/rulesets/${main_rs}")"

  for rule in pull_request required_status_checks commit_message_pattern non_fast_forward; do
    present="$(printf '%s' "$rs_body" | jq -r --arg r "$rule" '[.rules[]? | select(.type == $r)] | length')"
    if [ "${present:-0}" -ge 1 ]; then
      ok "the default-branch ruleset has a '${rule}' rule"
    else
      bad "the default-branch ruleset has a '${rule}' rule" ">= 1" "${present:-0}"
    fi
  done

  bypass="$(printf '%s' "$rs_body" | jq '.bypass_actors | length')"
  if [ "${bypass:-0}" -ge 1 ]; then
    ok "the default-branch ruleset has a bypass list"
  else
    bad "the default-branch ruleset has a bypass list" ">= 1 actor" "${bypass:-0}"
  fi
else
  bad "a ruleset targets the default branch" "one ruleset" "(none found)"
fi

# A ruleset targeting hotfix/**
hotfix_rs="$(printf '%s' "$rulesets" | jq -r '.[] | select(.conditions.ref_name.include // [] | any(startswith("refs/heads/hotfix"))) | .id' | head -1)"
if [ -n "$hotfix_rs" ]; then
  ok "a ruleset targets hotfix/** (id ${hotfix_rs})"
else
  bad "a ruleset targets hotfix/**" "one ruleset" "(none found)"
fi

# Branch protection restricts pushes to team-platform
restrictions="$(api "repos/${REPO_SLUG}/branches/main/protection" --jq '.restrictions.teams // [] | map(.slug) | join(",")')"
check_contains "branch protection restricts pushes to ${TEAM_PLATFORM}" "$TEAM_PLATFORM" "$restrictions"

# The policy-as-code script exists
if [ -f "curriculum/scripts/apply-rulesets.sh" ]; then
  ok "curriculum/scripts/apply-rulesets.sh exists"
else
  bad "curriculum/scripts/apply-rulesets.sh exists" "the file" "(missing)"
fi

# The runbook exists with a footer
policy="docs/runbooks/branch-policy.md"
if [ -f "$policy" ]; then
  ok "docs/runbooks/branch-policy.md exists"
  if grep -qE '^<!-- produced-by: Lab 05 — branch-rules -->$' "$policy"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 05 — branch-rules -->" "(missing)"
  fi
else
  bad "docs/runbooks/branch-policy.md exists" "the file" "(missing)"
fi

finish "Lab 05"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/05-branch-rules
git commit -m "docs: add Lab 05 - branch rules and rulesets as code"
```

---

### Task 4.7: Lab 06 — CI as the gate

**Files:** `curriculum/labs/06-ci-gate/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `.github/workflows/ci.yml` (seeded), `act`, `actionlint`, `zizmor`
- Produces: an extended `.github/workflows/ci.yml`, `docs/runbooks/flaky-test-triage.md`, `.semgrep/` rules in Lab 11

- [ ] **Step 1: Write `README.md`**

Scenario: *"Nobody should merge code that doesn't build, lint, test and scan clean.
Also: there's a test that fails only sometimes, and it has been eroding trust in CI."*

Tasks:
1. Extend `.github/workflows/ci.yml` into the full pipeline:
   - a **matrix** over Node 24 and Node 22 — but with a **static job name**.
     GitHub reports a matrix job's check as `<job> (<values>)`, so a matrix leg
     named `verify` reports `verify (24)`, and the ruleset's required context
     `verify` then matches nothing: the pull request sits at "Expected —
     Waiting for status to be reported" forever. Give the job a static
     `name: verify` and let the matrix vary underneath it.
   - **coverage** with the thresholds from `vitest.config.ts`
   - `pnpm audit --audit-level=high`, tolerating the one advisory the seed
     plants on purpose (GHSA-xvch-5gv4-984h, `minimist@1.2.5`) — it is
     deliberately old so Lab 11 has a Dependabot pull request to open. Exclude
     that advisory by id; every other advisory must still fail the gate.
   - a secret scan step (`gitleaks` or `trufflesecurity/trufflehog`)
   - a **job summary** step using `GITHUB_STEP_SUMMARY`
   - a **commitlint** step — Lab 01 tells the learner the message "will be
     enforced twice … by commitlint in CI from Lab 06", so CI has to run it
   Give the jobs stable names — the merge gate refers to them by name.
2. **Break it on purpose.** Add a failing test, and a flaky test (one that
   depends on `Math.random()` or on timing). Open a PR. Watch the checks go red.
3. **Wire the gate.** Add the CI job names to the Lab 05 ruleset's
   `required_status_checks`. Observe the merge button disabled with
   *"Expected — Waiting for status to be reported."*
4. **Understand required-check semantics**, and the classic footgun: a required
   check that is *never reported* blocks forever, while a check that is
   *skipped* usually does not. Test both — rename a job so the required
   context no longer matches, and watch the PR become permanently unmergeable.
   Then fix it.
5. **Triage the flake.** Diagnose it properly — a flaky test is a bug, not a
   nuisance. Fix it, and record the diagnosis in
   `docs/runbooks/flaky-test-triage.md` with the `<!-- produced-by: Lab 06 — ci-gate -->`
   footer.
6. **Run it locally** with `act`:
   ```bash
   act -j verify -P ubuntu-latest=nektos/act-environments-ubuntu:24.04
   ```
   Note the Windows/Docker path-mapping caveats. `act` is for *debugging*; CI
   remains the source of truth.
7. **Lint the workflow itself.** `actionlint` — see the toolchain table for how to
   install it; the npm package of that name has no binary. Fix what it finds. Then
   `uvx zizmor .github/workflows/` (or `pip install zizmor` then `zizmor`) —
   fix the security findings, notably unpinned actions. Pin third-party actions
   to a commit SHA.
8. **Commit hooks.** Add `lefthook` so the same lint and format checks run
   before a commit, not only in CI. Add `commitlint` so a non-conventional
   message fails locally.

Success criteria: `.github/workflows/ci.yml` on `main` contains a matrix, a
coverage step, an audit step and a secret-scan step; the ruleset's
`required_status_checks` lists the CI job contexts; a workflow run for `main`
has concluded `success`; `docs/runbooks/flaky-test-triage.md` exists with a
correct footer.

What this solves: *Enforceability*, and the "nobody has to remember" pain point.
Quality stops depending on which developer happened to run the right commands.

Enterprise reality: GHE adds larger runners, self-hosted runner fleets with
custom labels and autoscaling, Actions OIDC for short-lived cloud credentials,
and required workflows in rulesets.

- [ ] **Step 2: Write `hints.md`**

1. "The merge box on the PR page lists every check the base branch is waiting
   for. Copy the job names from there — they are the exact contexts the
   ruleset needs."
2. "`act -l` lists the jobs in the workflow. `act -j verify` runs one. On
   Windows, `act` needs `-P ubuntu-latest=nektos/act-environments-ubuntu:24.04`."
3. "If a PR becomes unmergeable with *'Expected — Waiting for status to be
   reported'*, a required check is not being reported under the name the
   ruleset expects. Compare the ruleset's `required_status_checks[].context`
   with the job names."

- [ ] **Step 3: Write `verify.sh`**

```bash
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
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/06-ci-gate
git commit -m "docs: add Lab 06 - CI as the merge gate"
```

---

### Task 4.8: Lab 07 — Ownership is code

**Files:** `curriculum/labs/07-ownership-codeowners/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `@$ORG_LOGIN/team-core` etc. — the teams created in Lab 00
- Produces: `.github/CODEOWNERS`, a `codeowner-approval` CI job, `docs/runbooks/code-ownership.md`

- [ ] **Step 1: Write `README.md`**

Scenario: *"`src/domain/` is core money logic. A change there should not merge
without someone from the core team looking at it."*

Tasks:
1. Write `.github/CODEOWNERS`. A team handle must name your organization
   literally — a file committed to git cannot read a shell variable — so
   substitute `{{ORG_LOGIN}}` with your organization's login (`$ORG_LOGIN` from
   `curriculum/scripts/env.sh`):
   ```
   # Default owner for everything in this repository.
   *                               @{{ORG_LOGIN}}/team-platform

   # Core money logic. Last match wins, so this overrides the rule above.
   /src/domain/                   @{{ORG_LOGIN}}/team-core

   # Operational documentation.
   /docs/runbooks/                @{{ORG_LOGIN}}/team-platform

   # The training overlay.
   /curriculum/                   @{{ORG_LOGIN}}/team-web
   ```
   Note the ordering rule — **the last matching pattern wins**. Deliberately
   include a rule that is overridden by a later one, and prove which applies by
   opening a PR that touches both paths and reading who got requested.
2. Open a PR touching `src/domain/pricing.ts`. Observe that GitHub
   **auto-requests** the team for review.
3. **Enforce it.** Turn on "require review from code owners" for `main`. On a
   public repository this is available on the Free plan — **verify it
   empirically** rather than assuming. Confirm the merge button stays disabled
   until a `team-core` member approves.
4. **Then build the check the native rule *cannot* express.** Native
   code-owner review does not stop a team member from approving their own
   team's code when they are also the PR author. Write a `codeowner-approval`
   CI job that:
   - parses `.github/CODEOWNERS`,
   - computes which paths the PR touched, via the files API:
     `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'`.
     (`github.event.pull_request.changed_files` is a *count*, not a list.)
   - fails unless an approving review came from an owner **who is not the PR author**.
   This is a real production pattern, not a workaround — teams need it even on
   Enterprise, because the platform rule is about *paths*, not about
   *independence of review*.
5. **Also enforce a branch naming convention**, with the same technique: a job
   that checks the head branch name matches
   `^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$`. The `hotfix` and `lab`
   prefixes are not optional: Lab 09 creates a `hotfix/…` branch, and the
   kit's own branches are `lab/NN-slug`. A regex that rejects them fails the
   kit's own pull requests — and if this job is a required status check, the
   hotfix pull request cannot merge even with a bypass.
6. **Produce the artifact.** Write `docs/runbooks/code-ownership.md`: the map,
   who to ask, how to request an exception, and why the "not the author" rule
   exists. End with `<!-- produced-by: Lab 07 — ownership-codeowners -->`.

Success criteria: `.github/CODEOWNERS` exists on `main` and parses; a PR
touching `/src/domain/` requested a `team-core` reviewer; a
`codeowner-approval` job exists in CI and has run; `docs/runbooks/code-ownership.md`
exists with a correct footer.

What this solves: *Enforceability + Traceability.* "The core team owns this"
becomes an enforceable rule instead of a Slack message; and every PR names its
accountable owners.

Enterprise reality: there are two different things here, and only one of them
is paid. The **branch-protection** sub-setting "Require review from Code
Owners" is available on public repositories on the Free plan — that is what
step 3 turns on. The **ruleset** rule `pull_request.require_code_owner_review`
is the paid variant. On Free and Team, rulesets give you auto-requesting only
— which is exactly why the
self-built CI check is worth writing.

- [ ] **Step 2: Write `hints.md`**

1. "CODEOWNERS must be in `.github/CODEOWNERS`, `docs/CODEOWNERS` or the root
   `CODEOWNERS`. Only `.github/CODEOWNERS` is versioned alongside everything
   else."
2. "A team handle must name your organization: `@your-org/team-core`. A file
   committed to git cannot read a shell variable, so type your organization's
   login literally — `source curriculum/scripts/env.sh` and then
   `echo $ORG_LOGIN` gives it to you."
3. "To prove which pattern wins, open a PR that touches both `/src/domain/`
   and `/docs/runbooks/` and look at the **Reviewers** box on the PR — GitHub
   shows the resolved owner."
4. "The API for existing review requests:
   `gh api repos/$REPO_SLUG/pulls/<n>/requested_reviewers --jq
   '.users[].login, .teams[].slug'`."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. CODEOWNERS exists on main and names a real team
co="$(api "repos/${REPO_SLUG}/contents/.github/CODEOWNERS?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if [ -n "$co" ]; then
  ok ".github/CODEOWNERS exists on main"
  check_contains "CODEOWNERS references ${TEAM_CORE}" "$TEAM_CORE" "$co"
  check_contains "CODEOWNERS references ${TEAM_PLATFORM}" "$TEAM_PLATFORM" "$co"
else
  bad ".github/CODEOWNERS exists on main" "the file" "(not found)"
fi

# 2. A PR touching src/domain/ requested a team-core reviewer
found=0
for pr in $(api "repos/${REPO_SLUG}/pulls?state=all&per_page=50" | jq -r '.[].number'); do
  files="$(api "repos/${REPO_SLUG}/pulls/${pr}/files" | jq -r '.[].filename')"
  case "$files" in
    *src/domain/*)
      teams="$(api "repos/${REPO_SLUG}/pulls/${pr}/requested_reviewers" --jq '.teams[]?.slug' 2>/dev/null)"
      if printf '%s' "$teams" | grep -q "$TEAM_CORE"; then
        ok "PR #${pr} touching src/domain/ requested ${TEAM_CORE}"
        found=1
        break
      fi
      ;;
  esac
done
if [ "$found" -eq 0 ]; then
  bad "a PR touching src/domain/ requested ${TEAM_CORE}" "one such PR" "(none found)"
fi

# 3. The codeowner-approval job exists
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
check_contains "CI contains a codeowner-approval job" "codeowner-approval" "$ci_content"

# 4. The runbook exists
own="docs/runbooks/code-ownership.md"
if [ -f "$own" ]; then
  ok "docs/runbooks/code-ownership.md exists"
  if grep -qE '^<!-- produced-by: Lab 07 — ownership-codeowners -->$' "$own"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 07 — ownership-codeowners -->" "(missing)"
  fi
else
  bad "docs/runbooks/code-ownership.md exists" "the file" "(missing)"
fi

finish "Lab 07"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/07-ownership-codeowners
git commit -m "docs: add Lab 07 - ownership as code"
```

---

### Task 4.9: Lab 08 — Release, gated by a human

**Files:** `curriculum/labs/08-release-environments/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `.github/workflows/release.yml` (learner-created), environment APIs
- Produces: environments `staging` and `production`, a GitHub Release, `docs/runbooks/release.md`, and the planted secret in `src/infra/config.ts`

- [ ] **Step 1: Write `README.md`**

Scenario: *"Merging to `main` should ship to staging automatically. Production must
never ship without a human saying yes."*

Tasks:
1. Write `.github/workflows/release.yml`: build → test → package → deploy to
   **staging** automatically; deploy to **production** behind an environment gate.
   The "deploy" is publishing a tarball as an artifact and recording a
   deployment — no cloud account is required, and none is needed to learn the
   mechanism.
2. Create the environments:
   ```bash
   gh api --method PUT repos/$REPO_SLUG/environments/staging --input .github/environments/staging.json
   gh api --method PUT repos/$REPO_SLUG/environments/production --input .github/environments/production.json
   ```
   Generate `.github/environments/production.json` with `jq`, so the reviewer id
   is resolved rather than typed by hand:
   ```bash
   TEACHME_ID="$(gh api "users/${TEACHME}" --jq .id)"
   jq -n --argjson id "$TEACHME_ID" '{
     wait_timer: 0,
     prevent_self_review: false,
     reviewers: [{ type: "User", id: $id }],
     deployment_branch_policy: {
       protected_branches: false,
       custom_branch_policies: true
     }
   }' > .github/environments/production.json
   ```
   The resulting file is:
   ```json
   {
     "wait_timer": 0,
     "prevent_self_review": false,
     "reviewers": [{ "type": "User", "id": 12345678 }],
     "deployment_branch_policy": {
       "protected_branches": false,
       "custom_branch_policies": true
     }
   }
   ```
   (The `id` above is an example shape — the real value comes from the `jq`
   command.) Note that environment protection rules are available for
   **public** repositories on the Free plan — this is the one enterprise gate
   you can actually pull the lever on for free.

   The branch policy itself is a **separate endpoint**. `deployment_branch_policy`
   is an object of two booleans; the *names* are created by:
   ```bash
   gh api --method POST repos/$REPO_SLUG/environments/production/deployment-branch-policies \
     -f name=main -f type=branch
   ```
   and read back with:
   `gh api repos/$REPO_SLUG/environments/production/deployment-branch-policies --jq '.branch_policies[].name'`.
3. Deploy to staging; watch the deployment appear in the environment's
   deployment history (`gh api repos/$REPO_SLUG/deployments`). The deploy job
   must carry `environment: staging` — only a job with an `environment:` key
   produces a deployment object at all, and without it the verifier fails for a
   reason this lab never explains.
4. Trigger the production deployment. **The workflow pauses**, waiting for a
   reviewer. Observe the pending deployment, then approve it as the teammate.
   Watch it complete.
5. **Trigger it by accident.** Start a production deploy without intending to,
   observe it sitting in "waiting for approval", then **reject** it. This is the
   "no accidental release" lesson, experienced rather than described.
6. Publish a **GitHub Release** with auto-generated notes:
   `gh release create v0.1.0 --generate-notes --title "v0.1.0" --repo "$REPO_SLUG"`.
7. **Plant the flaw.** On a **scratch branch — not `main`** — add a hardcoded
   credential to the config fallback in `src/infra/config.ts`:
   ```bash
   git switch -c lab/08-plant-secret
   ```
   ```ts
   // Legacy fallback — still referenced by the billing job.
   const LEGACY_API_KEY = 'sk_live_<REPLACE_WITH_32_RANDOM_CHARACTERS>';
   ```
   Replace the placeholder with **32 random letters and digits**, typed as
   **one continuous string literal** — for example `TESTONLY` followed by 23
   digits (9 + 23 = 32), so it is obviously fake to a human reader.

   Two details that matter:

   - **Type it yourself. Do not copy a value from this document.** This
     document is committed to a repository with secret-scanning push
     protection enabled. A literal credential-shaped string here would block
     the *plan's* own push — which is exactly what happened the first time
     this plan was written, and is itself a useful demonstration.
   - **One literal, no concatenation.** Push protection matches the raw text
     of the commit, so `'sk_live_' + 'abc…'` would *not* be caught and the lab
     would demonstrate nothing. Write it as a single string.

   Commit it, but **do not push it yet** — Lab 11 handles that. `main` must
   stay clean: an unpushed secret commit is still an ancestor of `main`, so
   every later push that carries it is blocked by push protection — including
   Lab 09's hotfix branch and Lab 10's push. The learner would hit a
   "secret detected" block in Lab 09, before the lab where it is the lesson.
8. **Produce the artifact.** Write `docs/runbooks/release.md` — the release
   runbook a 2am on-call person follows. End with
   `<!-- produced-by: Lab 08 — release-environments -->`.

Success criteria: the `staging` and `production` environments exist;
`production` has a protection rule with at least one required reviewer and a
deployment branch policy; at least one deployment to `production` succeeded; a
GitHub Release exists; `docs/runbooks/release.md` exists with a correct footer.

What this solves: *Enforceability* at the deployment boundary. "Don't release
without approval" becomes a platform gate, and the release process is documented
in code and in a runbook rather than in one person's memory.

Enterprise reality: GHE adds deployment branch policies, custom deployment
protection rules driven by apps, and audit-log integration answering "who
approved the production deploy at 3am".

- [ ] **Step 2: Write `hints.md`**

1. "`gh api repos/$REPO_SLUG/environments --jq '.environments[].name'` lists
   them. To see the protection: `gh api repos/$REPO_SLUG/environments/production
   --jq '.protection_rules'`."
2. "A workflow that targets an environment with required reviewers will sit in
   `waiting` state. Look at the run: `gh run list --workflow release.yml`."
3. "The pending deployment shows up as a deployment with no `success` status
   until the reviewer approves: `gh api repos/$REPO_SLUG/deployments --jq
   '.[] | {environment,statuses_url}'`."

- [ ] **Step 3: Write `verify.sh`**

```bash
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
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/08-release-environments
git commit -m "docs: add Lab 08 - release gated by a human"
```

---

### Task 4.10: Lab 09 — The hotfix path

**Files:** `curriculum/labs/09-hotfix-path/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: the Lab 05 rulesets and bypass list
- Produces: `docs/runbooks/hotfix.md`, `docs/runbooks/rollback.md`

- [ ] **Step 1: Write `README.md`**

Scenario: *"It is 23:40. Production is throwing errors. `main` is mid-sprint and not
releasable. Fix it now — without pretending the emergency didn't happen, and
without tearing down governance for everyone else."*

Tasks:
1. **Predict first.** Before touching anything: there is a ruleset on `main`
   (1 approval + status checks) and a looser ruleset on `hotfix/**`. The
   on-call engineer opens a PR from `hotfix/42-tax-rounding` → `main`.
   **Will the looser ruleset apply?** Write the answer down before you check.
   > It will not. A ruleset targeting `hotfix/**` governs pushes to the hotfix
   > branch and PRs **into** hotfix branches. It does not relax the rules on
   > `main`. Rulesets have no priority: all applicable rules aggregate and **the
   > most restrictive wins**. A looser ruleset can never relax a stricter one.
   Lab 05 step 5 already showed this. Now it costs you an incident.
2. **Use the mechanism that actually works — the bypass list.** The `main`
   ruleset has a bypass list. Add the teammate to it exactly as Lab 05 did —
   `actor_type: "User"`, `bypass_mode: "pull_request"` — so the bypass is a
   recorded merge rather than a direct push. Ship the hotfix.
   **Every bypass is recorded** — find yours in the audit trail in Lab 12. That
   record is the difference between "we shipped fast" and "we shipped fast, and
   anyone can prove exactly who authorised it".
3. **Or don't merge to `main` at all.** The other real answer: ship the fix
   from the hotfix branch *without* merging into `main` — cut a release from the
   hotfix branch, deploy it, and let `main` catch up later. Implement this path
   and compare it to step 2. Which would your team prefer, and what does each
   cost?
4. **Reconcile.** The sprint branch now lacks the fix. Open a PR `main` → your
   sprint branch (or cherry-pick) and land it *after* the sprint work is done.
   Explain why cherry-picking during an active sprint causes conflicts, and
   what the ordering rule is.
5. **Produce the artifacts.** Write `docs/runbooks/hotfix.md` and
   `docs/runbooks/rollback.md`. The hotfix runbook must answer: who may
   authorise a bypass, how is that authorisation recorded, and what is the
   reconciliation step. Both carry the
   `<!-- produced-by: Lab 09 — hotfix-path -->` footer.
6. **Contrast with the modern answer.** Merge queue (Team/Enterprise) exists
   precisely to make "main moved underneath my PR" safe — it re-tests each PR
   against the current `main` before merging. Read what it would and would not
   have solved here, and why it is not itself a hotfix mechanism. Note that
   the API surface for it is present in the CLI; **the plan, not the API, is the
   gate**.

Success criteria: a merged PR from a `hotfix/` branch exists; a release exists
whose tag was cut from the hotfix branch; both runbooks exist with correct
footers.

What this solves: *Enforceability without paralysis.* Emergency and routine
changes each follow their own track; governance is fast where it must be fast
and strict where it must be strict.

- [ ] **Step 2: Write `hints.md`**

1. "Cut the release from the hotfix branch without merging:
   Cut the release **before** you merge the hotfix. Head-branch auto-delete is
   GitHub's default for new repositories, so once the pull request merges,
   `hotfix/42-tax-rounding` is gone and there is nothing left to tag.

   `git switch hotfix/42-tax-rounding && gh release create v0.1.1 --target
   hotfix/42-tax-rounding --generate-notes --repo "$REPO_SLUG"`."
2. "To reconcile, open a PR from `main` into your sprint branch:
   `gh pr create --repo "$REPO_SLUG" --base <sprint-branch> --head main`."
3. "The bypass is set on the `main` ruleset, not on the hotfix branch. Get the
   ruleset id with `gh api repos/$REPO_SLUG/rulesets --jq '.[] | select(.name
   == \"main-protection\") | .id'`."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. A merged PR came from a hotfix branch
hotfix_pr=""
for pr in $(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" | jq -r '.[] | select(.merged_at != null) | .number'); do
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
release_target="$(api "repos/${REPO_SLUG}/releases" | jq -r '.[] | select(.target_commitish | startswith("hotfix/")) | .tag_name' | head -1)"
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
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/09-hotfix-path
git commit -m "docs: add Lab 09 - the hotfix path"
```

---

### Task 4.11: Lab 10 — InnerSource: reuse across teams

**Files:** `curriculum/labs/10-innersource-reuse/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: `${REPO_API}`, `${REPO_SHARED}`, `${REPO_WEB_APP}` from `env.sh`
- Produces: a cross-repository pull request, a published package, `docs/api/shared-tax-table.md`

- [ ] **Step 1: Write `README.md`**

Scenario: *"`web-app` needs the tax table that already exists in `platform-api`.
Duplicating it is forbidden. You are not on that team. What now?"*

Tasks:
1. **Search before you build.**
   ```bash
   gh search code "taxRateBps" --owner "$ORG"
   gh search repos "tax" --owner "$ORG"
   ```
   Record the search you ran and what you found. In a real enterprise this is
   why *Internal Repositories* — org-wide read access to every repository —
   exists.
2. **Open an issue in the source repository** proposing the change, not a
   surprise PR. Link it to the consuming repository's issue. This is the
   InnerSource courtesy norm: propose, then contribute.
3. **Open a cross-repo pull request.** Both repositories are in the same
   organization and you have push access to both, so GitHub allows it:
   ```bash
   # Clone the source repository first - it is a different repository from the
   # one you are standing in. Then work on a branch of it.
   git clone "https://github.com/${ORG}/${REPO_API}.git" ../platform-api
   cd ../platform-api
   git checkout -b feat/42-export-report
   # ... create the shared module here, and commit it ...
   git push "https://github.com/${ORG}/${REPO_API}.git" "feat/42-export-report:feat/42-export-report"

   > **Why the obvious form does not work.** `git push "${ORG}:feat/42-export-report"`
   > looks like a `remote:branch` pair, but git parses a repository argument
   > containing a `:` as a **URL** — so it tries to resolve a host named after
   > your organization and fails. Write the URL and the refspec separately, as
   > above.

   > And do not skip the clone: without it you are still standing in the lab
   > repository, and pushing its working copy would publish the entire
   > `orders-api` tree into `platform-api`.
   gh pr create --repo "${REPO_WEB_APP}" \
     --base main --head "${ORG}:feat/42-export-report" \
     --title "[Lab 10] Share the tax table across repositories"
   ```
   Get the `team-core` reviewer to approve.
4. **Publish for real consumption.** Rather than copy-paste, publish the shared
   code so the consumer installs it:
   - Option A — a GitHub Package (npm): publish `shared-lib` to GitHub Packages
     and consume it from `web-app` with a version range.
   - Option B — a pnpm workspace across both repositories.
   - Option C — a git submodule.
   Prove the consumer installs and imports it, and that the build fails if the
   dependency is wrong. Prefer **Option A**: it is what enterprises actually
   do, and it is the version that keeps the shared code *shared*.
5. **Produce the artifact.** Write `docs/api/shared-tax-table.md` — the
   reference for the shared module — and note how a consumer is expected to
   propose changes back upstream. End with
   `<!-- produced-by: Lab 10 — innersource-reuse -->`.
6. **Reflect.** Which of the repo-level rules would break if `platform-api` were
   in a different organization? (Cross-repo PRs, org-level rulesets, org
   Projects aggregation, org Discussions.) That is exactly why enterprises keep
   everything in one organization.

Success criteria: a pull request exists in `${REPO_WEB_APP}` whose head
repository is `${REPO_API}`; the shared package was published and consumed;
`docs/api/shared-tax-table.md` exists with a correct footer.

What this solves: *Visibility + reuse.* Code stops being invisible across team
boundaries, and the cost of contributing upward becomes the same as contributing
to your own team.

Enterprise reality: GHE adds Internal Repositories (org-wide read, write only
for the owning team) and advanced visibility policies. The cross-repo PR and
the shared-package publish are both real on the Free plan.

- [ ] **Step 2: Write `hints.md`**

1. "`gh search code taxRateBps --owner $ORG` searches across every repository
   in the organization. It needs `read:org`, which your token has."
2. "A cross-repo PR needs the head specified as `owner:branch`:
   `--head ${ORG}:feat/42-export-report`. Push the branch to the source repo
   first with `git push ${ORG}:feat/42-export-report`."
3. "To publish to GitHub Packages: add `.npmrc` with
   `//npm.pkg.github.com/:_authToken=\${NODE_AUTH_TOKEN}`, set
   `publishConfig.registry`, and create a package-scoped token."

- [ ] **Step 3: Write `verify.sh`**

```bash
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
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/10-innersource-reuse
git commit -m "docs: add Lab 10 - innersource reuse across teams"
```

---

### Task 4.12: Lab 11 — Supply chain and secrets

**Files:** `curriculum/labs/11-supply-chain-security/{README.md,hints.md,verify.sh}`

**Interfaces:**
- Consumes: the planted secret in `src/infra/config.ts` from Lab 08
- Produces: `.github/workflows/codeql.yml`, `.semgrep/*.yml`, `docs/runbooks/security-incident.md`
  (One workflow per scanner: CodeQL has its own, and the osv-scanner, gitleaks
  and semgrep steps are added to `ci.yml`. There is no `security.yml` — a file
  the verifier demanded and no step created would fail every run.)

- [ ] **Step 1: Write `README.md`**

Scenario: *"Security review is a meeting on someone's calendar. Replace it with
something that runs on every commit."*

Tasks:
1. **Enable and run CodeQL** for JavaScript/TypeScript (free on public
   repositories). Add `.github/workflows/codeql.yml`:
   ```yaml
   name: CodeQL
   on:
     push:
       branches: [main]
     pull_request:
     schedule:
       - cron: '17 4 * * 1'
   permissions:
     contents: read
     security-events: write
   jobs:
     analyze:
       name: analyze
       runs-on: ubuntu-latest
       permissions:
         security-events: write
         packages: read
         actions: read
         contents: read
       steps:
         - uses: actions/checkout@v4
         - uses: github/codeql-action/init@v3
           with:
             languages: javascript-typescript
         - uses: github/codeql-action/autobuild@v3
         - uses: github/codeql-action/analyze@v3
   ```
   Triage whatever it finds — in particular the **CSV-injection** flaw in
   `src/application/exportReport.ts` — the seed's `toCsv` carried the flaw,
   and Lab 01 copied the unsafe pattern into `exportOrderCsv`.
   **If CodeQL does not flag it**, that is itself the lesson: coverage differs
   by engine, which is why teams run more than one. Write the Semgrep rule in
   task 4 to catch it deterministically, and fix the flaw:
   ```ts
   const RISKY_PREFIX = /^[=+\-@]/;
   function csvCell(value: string): string {
     const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
     return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
   }
   ```
   Add a test that fails without the fix — a `customerId` of
   `=cmd|'/c calc'!A1` and one of `Acme, Inc.`.
2. **Dependabot.** Enable it:
   `gh api --method PUT repos/$REPO_SLUG/vulnerability-alerts`.
   It will open a PR for the outdated dependency. Review it, run it, merge it.
   Then configure `.github/dependabot.yml` with a weekly schedule and grouping
   rules. Note that `dependabot.yml` was seeded in Task 2.2 — extend it, and
   make sure the grouping produces the behaviour you want.
3. **Secret scanning push protection — live.** Push the hardcoded credential
   planted in Lab 08:
   ```bash
   git push origin main
   ```
   **GitHub rejects the push.** This is the centrepiece of the lab: the policy
   physically prevents the mistake, rather than a checklist reminding you not
   to make it. Then move the credential into environment configuration, commit
   a `.env.example`, and push successfully.
   If the push *succeeds*, the lab has failed — remove the string immediately
   and report it.
4. **Add `osv-scanner` and `gitleaks` to CI.** Run them locally first:
   ```bash
   osv-scanner scan source -r ./
   gitleaks detect --source . --no-banner
   ```
   Fix whatever they find.
5. **Add a custom Semgrep rule** for something the built-in scanners do not
   cover — for example, "no `console.log` left in `src/application/`":
   ```yaml
   # .semgrep/no-console-in-application.yml
   rules:
     - id: no-console-in-application
       message: console.log must not be used in application code.
       severity: ERROR
       languages: [typescript, javascript]
       paths:
         include:
           - "src/application/**"
       pattern: console.log(...)
   ```
   Run it, wire it into `ci.yml`, and watch it fail on a deliberate violation.
6. **SBOM and provenance.** Generate an SBOM with `syft` and attach it to the
   release:
   ```bash
   syft dir:. -o spdx-json > sbom.spdx.json
   ```
   Discuss what that gives an enterprise during an incident: "which of our
   services contained this vulnerable version?" becomes a query.
7. **Produce the artifact.** Write `docs/runbooks/security-incident.md` — what
   you do when a secret *does* leak. The order matters: **rotate first, then
   remove**, because assume it was harvested. End with
   `<!-- produced-by: Lab 11 — supply-chain-security -->`.

Success criteria: CodeQL and security workflows exist on `main`; a Dependabot PR
was merged; CI contains the `osv-scanner` and `gitleaks` steps; a `.semgrep/`
rule file exists; secret-scanning push protection is enabled; the CSV-injection
flaw is fixed and covered by a test; `docs/runbooks/security-incident.md` exists
with a correct footer.

What this solves: *Enforceability*, in the dimension where "someone must
remember" is most dangerous.

Enterprise reality: GHE adds the full GitHub Advanced Security suite, secret
scanning across the organization, dependency review on pull requests, push
protection on private repositories, immutable releases and artifact attestations.

- [ ] **Step 2: Write `hints.md`**

1. "Secret scanning push protection is already enabled on this repository —
   `gh api repos/$REPO_SLUG --jq .security_and_analysis`. You do not have to
   turn anything on for the push to be blocked."
2. "CodeQL findings appear under **Security → Code scanning** on the repository,
   and in the PR's Checks tab once the analysis completes."
3. "Semgrep's rule id must be unique and the file must be under a directory
   semgrep scans. `semgrep --config .semgrep/ src/` runs only your rules."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Push protection is on
push_prot="$(api "repos/${REPO_SLUG}" --jq '.security_and_analysis.secret_scanning_push_protection.status')"
check "secret-scanning push protection is enabled" "enabled" "$push_prot"

# 2. CodeQL and security workflows exist
for wf in codeql security; do
  exists="$(api "repos/${REPO_SLUG}/contents/.github/workflows/${wf}.yml?ref=main" --jq '.sha' 2>/dev/null)"
  if [ -n "$exists" ]; then
    ok ".github/workflows/${wf}.yml exists on main"
  else
    bad ".github/workflows/${wf}.yml exists on main" "the file" "(not found)"
  fi
done

# 3. CI scans for secrets and dependencies
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
check_contains "CI contains an osv-scanner step" "osv-scanner" "$ci_content"
check_contains "CI contains a gitleaks step" "gitleaks" "$ci_content"
check_contains "CI contains a semgrep step" "semgrep" "$ci_content"

# 4. A semgrep rule file exists
if compgen -G ".semgrep/*.yml" > /dev/null; then
  ok "a .semgrep rule file exists"
else
  bad "a .semgrep rule file exists" ".semgrep/*.yml" "(none found)"
fi

# 5. A Dependabot PR was merged
dependabot="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r '.[] | select(.merged_at != null) | select(.user.login | test("dependabot")) | .number' | head -1)"
if [ -n "$dependabot" ]; then
  ok "a Dependabot pull request was merged (#${dependabot})"
else
  bad "a Dependabot pull request was merged" "one merged PR" "(none found)"
fi

# 6. The CSV flaw is fixed on main
export_content="$(api "repos/${REPO_SLUG}/contents/src/application/exportReport.ts?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if printf '%s' "$export_content" | grep -q "csvCell"; then
  ok "the CSV export quotes and neutralises cells"
else
  bad "the CSV export quotes and neutralises cells" "a csvCell helper" "(not found on main)"
fi

# 7. The incident runbook exists
inc="docs/runbooks/security-incident.md"
if [ -f "$inc" ]; then
  ok "docs/runbooks/security-incident.md exists"
  if grep -qE '^<!-- produced-by: Lab 11 — supply-chain-security -->$' "$inc"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 11 — supply-chain-security -->" "(missing)"
  fi
else
  bad "docs/runbooks/security-incident.md exists" "the file" "(missing)"
fi

finish "Lab 11"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/11-supply-chain-security
git commit -m "docs: add Lab 11 - supply chain and secrets"
```

---

### Task 4.13: Lab 12 — Governance and the audit trail

**Files:** `curriculum/labs/12-governance-drill/{README.md,hints.md,verify.sh}`
- Plus the learner-created `curriculum/scripts/audit-trail.sh` (seeded in Task 3.3, to be extended)

**Interfaces:**
- Consumes: `curriculum/scripts/audit-trail.sh`, `curriculum/scripts/check-docs.sh`
- Produces: `docs/adr/ADR-0002-release-governance.md`, `docs/runbooks/offboarding.md`

- [ ] **Step 1: Write `README.md`**

Scenario: *"Audit time. Someone asks: who changed `src/domain/pricing.ts` in the last 90
days, who reviewed it, was any gate bypassed, and what was deployed to
production? No spreadsheets. No Slack archaeology. You have an afternoon."*

Tasks:
1. **Reconstruct.** Extend `curriculum/scripts/audit-trail.sh` (seeded in the kit)
   so it answers the audit questions from the API:
   - Which PRs touched `src/domain/` in the last 90 days, and who approved each?
   - Which merges bypassed a rule, and who did it?
   - Which commits reached `main`, and which environment approval unblocked each
     production deployment?
   Add a `--since` filter and a `--format json` mode. The seeded version covers
   merged PRs, reviews, commits, deployments, workflow runs and rulesets; you
   are adding path filtering and the bypass question.
2. **Answer the audit questions** with it. Paste the answers into
   `docs/adr/ADR-0002-release-governance.md` alongside the governance model:
   which rulesets exist, who can bypass them, and what the emergency path is.
   End with `<!-- produced-by: Lab 12 — governance-drill -->`.
3. **Offboarding drill — the EMU stand-in.** The order matters: remove them
   from the **teams first**, then from the organization, then prove the access
   is gone, and only then revoke the credential.

   ```bash
   # 1. Capture a token for the teammate, so you can prove access is gone
   #    AFTER you remove them but BEFORE you revoke the credential.
   TEACH_TOKEN="$(gh auth token --user "$TEACHME")"

   # 2. Teams first. Removing the organization membership first leaves the
   #    team memberships dangling, and the next DELETE answers 404.
   gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
   gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"

   # 3. Then the organization membership.
   gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"

   # 4. Prove the access is gone, using the captured token.
   GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq .full_name 2>&1 | head -2

   # 5. Now revoke the credential.
   gh auth logout --user "$TEACHME"

   # 6. Re-invite them — the labs need them for a re-run.
   gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
   ```

   Step 4 is the one that proves it: you cannot "try an action as them" once
   the token is gone, so the credential has to outlive the removal — by
   exactly one step.
   Write `docs/runbooks/offboarding.md`: the checklist a real enterprise runs
   when someone leaves. Note that on GHE with EMU, this is *automatic* on IdP
   deprovisioning; without EMU, "they still had access to three repositories" is
   a real and common incident. End with the Lab 12 footer.
4. **Doc provenance audit.** Run:
   ```bash
   bash curriculum/scripts/check-docs.sh
   ```
   Every file under `docs/` must carry a `<!-- produced-by: Lab NN — ... -->`
   footer. Fix any that do not, by adding the footer — or, if a document
   genuinely has no producing lab, move it out of `docs/`.
5. **Write the governance summary** — one page answering "how is change
   controlled in this repository, and who can override it?" Save it as
   `docs/runbooks/governance-summary.md`.

Success criteria: `curriculum/scripts/audit-trail.sh` runs and its output
contains the Lab 01 PR and at least one bypass; `docs/adr/ADR-0002-release-governance.md`
and `docs/runbooks/offboarding.md` exist with correct footers;
`check-docs.sh` reports zero problems; the teammate was removed and re-invited.

What this solves: *Traceability.* Requirement → code → review → approval →
deployment → release is one query, not a week of archaeology.

Enterprise reality: GHE adds the org audit log UI, SAML SSO, EMU and IP allow
lists. Your script is the hand-rolled equivalent — which is itself a lesson:
enterprises buy the platform feature to get this reliably.

- [ ] **Step 2: Write `hints.md`**

1. "For path filtering, ask the API for the files each PR touched:
   `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'` and filter for
   `src/domain/`."
2. "A bypass is visible as a merge performed with `--admin`. The API's
   `merged_by` field plus the absence of an approving review is the signal."
3. "`gh api orgs/$ORG/memberships/$TEACHME --method DELETE` removes the org
   membership. Team membership is a separate endpoint."

- [ ] **Step 3: Write `verify.sh`**

```bash
#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. The audit script runs
if bash curriculum/scripts/audit-trail.sh >/dev/null 2>&1; then
  ok "curriculum/scripts/audit-trail.sh runs"
else
  bad "curriculum/scripts/audit-trail.sh runs" "exit 0" "non-zero exit"
fi

# 2. Its output mentions the governance artifacts
audit_out="$(bash curriculum/scripts/audit-trail.sh 2>/dev/null || true)"
check_contains "the audit trail lists rulesets in force" "Rulesets in force" "$audit_out"
check_contains "the audit trail lists deployments" "Deployments" "$audit_out"
# "Rulesets in force" and "Deployments" are the seeded script's own section
# headings - they print whenever the script runs at all, so they prove nothing.
# What the success criteria actually demand is the Lab 01 pull request and a
# merge that bypassed a rule.
check_contains "the audit trail contains a bypass" "bypass" "$audit_out"

# 3. The ADR and the runbooks exist
for p in docs/adr/ADR-0002-release-governance.md docs/runbooks/offboarding.md docs/runbooks/governance-summary.md; do
  if [ -f "$p" ]; then
    ok "${p} exists"
    if grep -qE '^<!-- produced-by: Lab 12 — governance-drill -->$' "$p"; then
      ok "${p} has a provenance footer"
    else
      bad "${p} has a provenance footer" "<!-- produced-by: Lab 12 — governance-drill -->" "(missing)"
    fi
  else
    bad "${p} exists" "$p" "(missing)"
  fi
done

# 4. Every doc has a provenance footer
if bash curriculum/scripts/check-docs.sh >/dev/null 2>&1; then
  ok "every file under docs/ has a valid provenance footer"
else
  bad "every file under docs/ has a valid provenance footer" "0 problems" "$(bash curriculum/scripts/check-docs.sh 2>&1 | tail -1)"
fi

# 5. The teammate is back in the organization (removed then re-invited)
# GET /orgs/{org}/members/{username} answers 204 with NO body for a confirmed
# member, and gh api prints nothing and exits 0 on a 204 - so reading .state
# from it silently yields nothing. Use the member list instead.
member_login="$(api "orgs/${ORG}/members?per_page=100" --jq ".[] | select(.login==\"${TEACHME}\") | .login" 2>/dev/null | head -1)"
check "teammate ${TEACHME} is an active org member again" "active" "$member_state"

finish "Lab 12"
```

- [ ] **Step 4: Commit**

```bash
git add curriculum/labs/12-governance-drill
git commit -m "docs: add Lab 12 - governance and the audit trail"
```

---

## Phase 5 — Learner environment setup (gated)

### Task 5.1: Provision the learner environment

**This task performs outward-facing actions and must be confirmed with the user
immediately before it starts.**

**Files:**
- Modify: `.github/ISSUE_TEMPLATE/config.yml` (the placeholder substitution from `curriculum/setup.md` §6)
- Modify: `curriculum/enterprise-mapping.md` (the probe table from Step 6)

**Interfaces:**
- Consumes: `curriculum/setup.md`
- Produces: the organization, teams, three repositories, the teammate account (created by the user, not by the agent), and the transferred lab repository

- [ ] **Step 1: Confirm with the user**

State plainly what will happen:

- A GitHub organization named `$ORG_LOGIN` (your own handle plus `-emu`) will
  be created under your account. **That login is global and permanent** — once
  claimed it belongs to you, and no one else can ever use it.
- A second GitHub account will be created by **you** (not by the agent) for the
  teammate simulator.
- Three sibling repositories will be created, and they will be **public**.
- The teammate will be granted `push` on the lab repository through
  `team-core`.
- The lab repository will be **transferred** into the organization, changing its
  URL to `github.com/$ORG_LOGIN/xghcollab`. The old URL redirects permanently,
  and the transfer can be reversed — but the change is outward-facing and
  visible to anyone watching the account.

Ask for explicit confirmation before running any of it.

- [ ] **Step 2: The user creates the teammate account**

Guide them through `curriculum/setup.md` §1. They create the account themselves —
an agent creating an account under someone's email address is not something to
do on their behalf.

- [ ] **Step 3: Create the organization, teams, repositories and membership**

Follow `curriculum/setup.md` §2. Verify each step with `gh api` before moving on.

- [ ] **Step 4: Transfer the repository**

Follow `curriculum/setup.md` §3 — it creates the sibling repositories and transfers
this repository, and it ends with `git remote set-url`.

- [ ] **Step 5: Enable Discussions and Dependabot**

Follow `curriculum/setup.md` §4 and §5 — the team grants and the repository
features.

- [ ] **Step 6: Run the capability probe and record the results**

```bash
bash curriculum/scripts/probe-capabilities.sh
```

(The probe is `curriculum/setup.md` §7.)

Paste the table into the `## Your environment's actual results` section of
`curriculum/enterprise-mapping.md`, and note every row that disagrees with the §8 matrix.

- [ ] **Step 7: Run Lab 00's verification**

```bash
bash curriculum/labs/00-setup/verify.sh
```
Expected: all assertions pass.

---

### Task 5.2: The learner's run

**This is the learner's work, not the agent's.** The agent's job is to be
available and to fix the kit when a lab's instructions turn out to be wrong.

The learner works through Labs 01–12 in order, in the learner environment, and
each lab ends in a merged pull request. When they are done, `main`'s history
tells the story of the twelve labs.

**Phase 7 cannot run before this does.** The final audit checks the state the
learner's run produces, so if the learner has not finished, defer Phase 7 —
do not run it against a rehearsal environment and call it the learner's.

---

## Phase 6 — Rehearsal (proves the kit works)

### Task 6.1: Rehearse Labs 01–12 in a throwaway organization

**Why a throwaway org.** The learner's repository history must tell the story of
the 12 labs in order, one merged PR each. Rehearsing inside the learner's
repository would double every PR. So the rehearsal runs against a separate
organization, in a **separate working tree**, driven by `env.sh`'s tier switch.

**This task creates and deletes outward-facing objects, so it needs the same
consent gate as Phase 5.** Step 1 and Step 6 both ask.

**Files:** none in the learner's repository; the rehearsal organization is
created, and deleted in Phase 7.

**Interfaces:**
- Consumes: the full kit, plus the teammate account
- Produces: a defect list; a proven kit

- [ ] **Step 1: Confirm with the user**

State plainly what will happen: a **second** GitHub organization named
`$REHEARSAL_ORG` (your handle plus `-rehearsal`) will be created under your
account; four repositories inside it will be created and made public; three
teams will be created; and the organization will be deleted in Phase 7, which
destroys its history permanently. Ask for explicit confirmation.

- [ ] **Step 2: Create the rehearsal organization**

**GitHub does not expose organization creation on github.com** — there is no
`POST /orgs`, as `curriculum/setup.md` §2.1 explains. It is a browser flow:

Go to <https://github.com/organizations/new> and create it, with the login
exactly `$REHEARSAL_ORG`. Then verify:

```bash
source curriculum/scripts/env.sh || exit 1
gh api "orgs/${REHEARSAL_ORG}" --jq .login
```

Expected: your rehearsal organization login.

- [ ] **Step 3: Mirror the repositories, the teams and the membership**

```bash
gh repo create "${REHEARSAL_ORG}/xghcollab"   --public --add-readme
gh repo create "${REHEARSAL_ORG}/platform-api" --public --add-readme
gh repo create "${REHEARSAL_ORG}/shared-lib"   --public --add-readme
gh repo create "${REHEARSAL_ORG}/web-app"      --public --add-readme

gh api --method POST "orgs/${REHEARSAL_ORG}/teams" -f name=team-core \
  -f description='Core money logic' -f privacy=closed
gh api --method POST "orgs/${REHEARSAL_ORG}/teams" -f name=team-platform \
  -f description='Platform and APIs' -f privacy=closed
gh api --method POST "orgs/${REHEARSAL_ORG}/teams" -f name=team-web \
  -f description='Web clients' -f privacy=closed

gh api --method PUT "orgs/${REHEARSAL_ORG}/memberships/${TEACHME}" --jq .state
```

Verify every object you created — a rehearsal that silently failed to create
its organization would still report success otherwise:

```bash
gh api "orgs/${REHEARSAL_ORG}" --jq .login
for r in xghcollab platform-api shared-lib web-app; do
  printf '%-14s ' "$r"
  gh api "repos/${REHEARSAL_ORG}/${r}" --jq .full_name
done
for t in team-core team-platform team-web; do
  printf '%-14s ' "$t"
  gh api "orgs/${REHEARSAL_ORG}/teams/${t}" --jq .slug
done
```

Expected: four repository names, three team slugs, and your organization login.

The teammate must accept the organization invitation before their membership
becomes `active` — the same rule as `curriculum/setup.md` §2.3.

- [ ] **Step 4: Push the kit into the rehearsal repository**

From the **learner's** clone:

```bash
git remote add rehearsal "https://github.com/${REHEARSAL_ORG}/xghcollab.git"
git push rehearsal main
```

- [ ] **Step 5: Rehearse each lab in a separate clone**

The rehearsal runs in its own working tree, so the learner's checkout is never
touched and no lab artefact can end up in the learner's history:

```bash
git clone "https://github.com/${REHEARSAL_ORG}/xghcollab.git" ../xghcollab-rehearsal
cd ../xghcollab-rehearsal
export XGH_TIER=rehearsal
source curriculum/scripts/env.sh || exit 1
echo "$XGH_TIER -> $ORG_LOGIN / $REPO_SLUG"
```

Expected: `rehearsal -> <your-handle>-rehearsal / <your-handle>-rehearsal/xghcollab`.

**The tier switch is what makes the rehearsal a mirror.** It sets `ORG_LOGIN`,
`REPO_SLUG`, `ORG`, `OWNER`, `REPO_API`, `REPO_SHARED` and `REPO_WEB_APP` from
one variable — so the labs cannot reach back into the learner's organization
or its sibling repositories. Overriding `REPO_SLUG` alone does not: the
sibling repositories derive from `ORG`, and `ORG_LOGIN` would still name the
learner's organization.

For labs 01 through 12, in order, run the lab's tasks as described, then run
that lab's `verify.sh`. **Any FAIL is a kit defect**: fix the kit in the
learner's repository, push it to the rehearsal repository, and re-run the lab.

```bash
# from the learner's clone:
git push rehearsal main
# then, in the rehearsal clone:
git pull origin main
```

Record every defect in a list. The goal is zero failures.

- [ ] **Step 6: Verify the whole chain**

In the rehearsal clone:

```bash
XGH_TIER=rehearsal bash curriculum/labs/verify-all.sh
```

Expected: every lab reports PASS.

- [ ] **Step 7: Record the rehearsal's results**

Before the organization is deleted, record what the rehearsal produced — it is
the only evidence the rehearsal ever happened:

```bash
gh pr list --repo "${REHEARSAL_ORG}/xghcollab" --state merged \
  --json number,title --limit 50
```

Save that list and the defect list alongside the plan. The organization itself
is deleted in Phase 7.

---

## Phase 7 — Delivery and audit

### Task 7.1: Final audit against the spec's acceptance criteria

**This task audits the learner's run, so Task 5.2 must have happened first.**
Do not run it against a rehearsal environment and call that the learner's.

**Files:**
- Modify: `curriculum/enterprise-mapping.md` (final probe results)

**Interfaces:**
- Consumes: the completed kit and the learner's run
- Produces: a verified curriculum

- [ ] **Step 1: Run the full verification**

```bash
bash curriculum/labs/verify-all.sh
```

Expected: all **13** labs PASS — Lab 00 through Lab 12.

- [ ] **Step 2: Run the doc provenance check**

```bash
bash curriculum/scripts/check-docs.sh
```
Expected: `0 problem(s)`.

- [ ] **Step 3: Check the acceptance criteria from the spec**

Every row below names a command that can fail. A row that says "read the file"
is not a check.

| # | Criterion | How to check |
|---|---|---|
| 1 | `verify-all.sh` passes for all 13 labs (Lab 00 through Lab 12) after a clean run from Lab 00 | Step 1 |
| 2 | Every lab README has scenario, tasks, exact commands, success criteria, "What this solves", "Enterprise reality", and a "Resume point" SHA | `for f in curriculum/labs/*/README.md; do for h in "## What you will practise" "## Tasks" "## Success criteria" "## What this solves" "## Enterprise reality" "## Resume point"; do grep -qF "$h" "$f" \|\| echo "MISSING $h in $f"; done; done` — expect no output |
| 3 | Every lab has a `hints.md` with three levels and a `verify.sh` with non-empty assertions | `for f in curriculum/labs/*/hints.md; do [ "$(grep -cE '^[0-9]+\. ' "$f")" -ge 3 ] \|\| echo "FEW LEVELS $f"; done`; `for f in curriculum/labs/*/verify.sh; do grep -qE '(^|[[:space:]])(ok|check|check_contains) ' "$f" \|\| echo "NO ASSERTIONS $f"; done` — expect no output |
| 4 | `enterprise-mapping.md` exists, is probe-verified, and records the three corrections | `grep -qF "Org-wide rulesets are Team/Enterprise" curriculum/enterprise-mapping.md`; `grep -qF "Required code-owner review is available on public repos on Free" curriculum/enterprise-mapping.md`; `grep -qF "Branch push restrictions and ruleset bypass lists require an org-owned repo" curriculum/enterprise-mapping.md`; `grep -qF "https://docs.github.com" curriculum/enterprise-mapping.md` |
| 5 | `feature-glossary.md` covers the required breadth | `for t in Issues Discussions "Projects v2" Pull requests CODEOWNERS "Branch protection" Rulesets "GitHub Actions" Environments Releases Packages Codespaces "Merge queue" CodeQL Dependabot "Secret scanning" Webhooks "Audit log" "Enterprise Managed Users" "SAML SSO"; do grep -qiF "$t" curriculum/feature-glossary.md \|\| echo "MISSING $t"; done` — expect no output |
| 6 | `toolchain.md` lists every tool with a Windows install command and its lab | `for f in curriculum/toolchain.md; do grep -qF "Windows install" "$f" \|\| echo "NO WINDOWS COLUMN"; done`; and every row of the Required table names a Lab and a Windows install command |
| 7 | Every `docs/` file has a footer; every `curriculum/` file has the banner | `bash curriculum/scripts/check-docs.sh`; `find curriculum -name '*.md' -print0 \| xargs -0 -I{} sh -c 'head -1 "{}" \| grep -q "^> 🧪 Training artifact" \|\| echo "MISSING BANNER: {}"'` — expect no output. **Do not use `curriculum/**/*.md`**: `globstar` is off by default in bash, so `**` collapses to `*` and the check silently inspects the wrong files |
| 8 | The git history tells the story of the 12 labs in order, each as a merged PR | `git log --first-parent --merges --oneline main \| wc -l` is at least 12, and `git log --first-parent --merges --oneline main` lists them in lab order. `--merges` matters: a squashed merge produces no merge commit, so a *correct* history would otherwise fail the check |

- [ ] **Step 4: Refresh the capability probe results**

```bash
bash curriculum/scripts/probe-capabilities.sh
```

Paste the table into the `## Your environment's actual results` section of
`curriculum/enterprise-mapping.md`, and note every row that disagrees with the
§8 matrix.

- [ ] **Step 5: Delete the rehearsal organization**

Only if Task 6.1 created one. **This is permanent** — it destroys the
organization and all four repositories, and their history with them. Confirm
with the user first, and only after the audit above has passed.

```bash
gh api --method DELETE "orgs/${REHEARSAL_ORG}"
git remote remove rehearsal
```

- [ ] **Step 6: Commit the final state**

```bash
git add curriculum/enterprise-mapping.md
git commit -m "docs: record final environment capability probe results"
```

Stage the file by name. `git add -A` would sweep in editor droppings, scratch
files and anything else in the working tree.

---

## Execution Notes

**Order of execution.** Phases 0–4 are construction and can run in one pass.
Phase 5 needs the user: the environment is provisioned with their consent, and
then *they* work the labs (Task 5.2). Phase 6 rehearses the kit in a
throwaway organization, and follows Phase 5 because it needs the teammate
account. Phase 7 audits the learner's run, so it follows Task 5.2.

**What the agent should not do.** Do not create the teammate account — the
user creates it, and an agent registering an account under someone's email
address is not appropriate. Do not merge anything into the learner's `main`
without the user's say-so. Do not delete the rehearsal organization before
Phase 7 has passed, and not without the user's confirmation.

**One rule for a failing assertion.** When a `verify.sh` assertion fails,
decide which of two things happened, and act accordingly:

- **The API returned a shape the assertion did not expect.** Fix the
  assertion — and say so in the commit message, and keep the assertion
  meaningful. Do not weaken it into something that always passes.
- **The learner did not do the task.** Leave the assertion alone.

This overrides "any FAIL is a kit defect" from Task 6.1: a rehearsal failure
can be a kit defect *or* a stale environment, and the distinction matters.

**Where the plan can legitimately diverge.** The GitHub API returns slightly
different shapes over time, and some plan gates are not discoverable from
documentation alone.
