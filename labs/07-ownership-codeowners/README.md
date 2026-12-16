> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 07 — Ownership is code

**Scenario.** `src/domain/` is core money logic. A change there should not merge
without someone from the core team looking at it.

**Estimated time:** 60 minutes
**Prerequisites:** Lab 05

## What you will practise

- `.github/CODEOWNERS`: patterns, teams and the **last match wins** rule.
- Automatic review requests, and requiring code-owner review on a public
  repository.
- Building the check the native rule cannot express — that the approving owner
  is **not the PR author**.
- Enforcing a branch naming convention with the same technique.

## Tasks

Source the environment file in each new terminal:

```bash
source scripts/env.sh
```

### 1. Write `.github/CODEOWNERS`

A team handle must name your organization literally — a file committed to git
cannot read a shell variable — so substitute `{{ORG_LOGIN}}` with your
organization's login (`$ORG_LOGIN` from `scripts/env.sh`):

```
# Default owner for everything in this repository.
*                               @{{ORG_LOGIN}}/team-platform

# Core money logic. Last match wins, so this overrides the rule above.
/src/domain/                   @{{ORG_LOGIN}}/team-core

# Operational documentation.
/docs/runbooks/                @{{ORG_LOGIN}}/team-platform

# The training overlay.
/labs/                         @{{ORG_LOGIN}}/team-web
/scripts/                      @{{ORG_LOGIN}}/team-web
```

For example:

```bash
sed "s|{{ORG_LOGIN}}|${ORG_LOGIN}|g" .github/CODEOWNERS > .github/CODEOWNERS.tmp
mv .github/CODEOWNERS.tmp .github/CODEOWNERS
```

Note the ordering rule — **the last matching pattern wins**. Deliberately
include a rule that is overridden by a later one, and prove which applies by
opening a PR that touches both paths and reading who got requested.

### 2. Open a PR touching `src/domain/pricing.ts`

Observe that GitHub **auto-requests** the team for review.

### 3. Enforce it

Turn on "require review from code owners" for `main`. On a public repository
this is available on the Free plan — **verify it empirically** rather than
assuming. Confirm the merge button stays disabled until a `team-core` member
approves.

### 4. Build the check the native rule _cannot_ express

Native code-owner review does not stop a team member from approving their own
team's code when they are also the PR author. Write a `codeowner-approval` CI
job that:

- parses `.github/CODEOWNERS`;
- computes which paths the PR touched, via the files API:
  `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'`.
  (`github.event.pull_request.changed_files` is a _count_, not a list.)
- fails unless an approving review came from an owner **who is not the PR
  author**.

This is a real production pattern, not a workaround — teams need it even on
Enterprise, because the platform rule is about _paths_, not about _independence
of review_.

### 5. Enforce a branch naming convention

With the same technique, add a job that checks the head branch name matches:

```
^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$
```

The `hotfix` and `lab` prefixes are not optional: Lab 09 creates a `hotfix/…`
branch, and the kit's own branches are `lab/NN-slug`. A regex that rejects them
fails the kit's own pull requests — and if this job is a required status check,
the hotfix pull request cannot merge even with a bypass.

### 6. Produce the artifact

Write `docs/runbooks/code-ownership.md`: the map, who to ask, how to request an
exception, and why the "not the author" rule exists. End it with:

```html
<!-- produced-by: Lab 07 — ownership-codeowners -->
```

## Success criteria

- `.github/CODEOWNERS` exists on `main` and parses.
- A PR touching `/src/domain/` requested a `team-core` reviewer.
- A `codeowner-approval` job exists in CI and has run.
- `docs/runbooks/code-ownership.md` exists with a
  `<!-- produced-by: Lab 07 — ownership-codeowners -->` footer.

Check your work:

```bash
bash labs/07-ownership-codeowners/verify.sh
```

## What this solves

_Enforceability + Traceability._ "The core team owns this" becomes an
enforceable rule instead of a Slack message; and every PR names its accountable
owners.

## Enterprise reality

There are two different things here, and only one of them is paid. The
**branch-protection** sub-setting "Require review from Code Owners" is available
on public repositories on the Free plan — that is what step 3 turns on. The
**ruleset** rule `pull_request.require_code_owner_review` is the paid variant.
On Free and Team, rulesets give you auto-requesting only — which is exactly why
the self-built CI check is worth writing.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
