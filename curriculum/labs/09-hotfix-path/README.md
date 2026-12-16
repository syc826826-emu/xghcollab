> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 09 — The hotfix path

**Scenario.** It is 23:40. Production is throwing errors. `main` is mid-sprint
and not releasable. Fix it now — without pretending the emergency didn't
happen, and without tearing down governance for everyone else.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 05

## What you will practise

- The **aggregation rule** for rulesets, under pressure: a looser ruleset on
  `hotfix/**` never relaxes the rules on `main`.
- The mechanism that actually works: a recorded **bypass** (`bypass_actors` with
  `bypass_mode: "pull_request"`).
- The alternative: shipping a release from the hotfix branch without merging to
  `main` — and reconciling afterwards.
- Writing the hotfix and rollback runbooks.
- Why a merge queue is not a hotfix mechanism.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Predict first

Before touching anything: there is a ruleset on `main` (1 approval + status
checks) and a looser ruleset on `hotfix/**`. The on-call engineer opens a PR
from `hotfix/42-tax-rounding` → `main`. **Will the looser ruleset apply?**
Write the answer down before you check.

> It will not. A ruleset targeting `hotfix/**` governs pushes to the hotfix
> branch and PRs **into** hotfix branches. It does not relax the rules on
> `main`. Rulesets have no priority: all applicable rules aggregate and **the
> most restrictive wins**. A looser ruleset can never relax a stricter one.

Lab 05 step 5 already showed this. Now it costs you an incident.

### 2. Use the mechanism that actually works — the bypass list

The `main` ruleset has a bypass list. Add the teammate to it exactly as Lab 05
did — `actor_type: "User"`, `bypass_mode: "pull_request"` — so the bypass is a
recorded merge rather than a direct push. Ship the hotfix.

**Every bypass is recorded** — find yours in the audit trail in Lab 12. That
record is the difference between "we shipped fast" and "we shipped fast, and
anyone can prove exactly who authorised it".

### 3. Or don't merge to `main` at all

The other real answer: ship the fix from the hotfix branch _without_ merging
into `main` — cut a release from the hotfix branch, deploy it, and let `main`
catch up later.

Cut the release **before** you merge the hotfix: head-branch auto-delete is
GitHub's default for new repositories, so once the pull request merges,
`hotfix/42-tax-rounding` is gone and there is nothing left to tag.

```bash
git switch hotfix/42-tax-rounding
gh release create v0.1.1 --target hotfix/42-tax-rounding --generate-notes --repo "$REPO_SLUG"
```

Implement this path and compare it to step 2. Which would your team prefer, and
what does each cost?

### 4. Reconcile

The sprint branch now lacks the fix. Open a PR `main` → your sprint branch (or
cherry-pick) and land it _after_ the sprint work is done:

```bash
gh pr create --repo "$REPO_SLUG" --base <sprint-branch> --head main
```

Explain why cherry-picking during an active sprint causes conflicts, and what
the ordering rule is.

### 5. Produce the artifacts

Write `docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md`. The hotfix
runbook must answer: who may authorise a bypass, how is that authorisation
recorded, and what is the reconciliation step. Both files end with:

```html
<!-- produced-by: Lab 09 — hotfix-path -->
```

### 6. Contrast with the modern answer

Merge queue (Team/Enterprise) exists precisely to make "main moved underneath
my PR" safe — it re-tests each PR against the current `main` before merging.
Read what it would and would not have solved here, and why it is not itself a
hotfix mechanism. Note that the API surface for it is present in the CLI;
**the plan, not the API, is the gate**.

## Success criteria

- A merged PR from a `hotfix/` branch exists.
- A release exists whose tag was cut from the hotfix branch.
- `docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md` exist with the
  `<!-- produced-by: Lab 09 — hotfix-path -->` footer.

Check your work:

```bash
bash curriculum/labs/09-hotfix-path/verify.sh
```

## What this solves

_Enforceability without paralysis._ Emergency and routine changes each follow
their own track; governance is fast where it must be fast and strict where it
must be strict.

## Enterprise reality

GHE's merge queue and required workflows handle the "main moved underneath the
PR" case that a ruleset with a hotfix exception alone does not.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
