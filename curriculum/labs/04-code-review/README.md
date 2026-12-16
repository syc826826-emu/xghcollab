> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 04 — Code review, both sides

**Scenario.** You merged Lab 01's pull request. Open the follow-up PR, review it
properly — then take the other seat and review theirs.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 01

## What you will practise

- The review state machine: request changes → fix → approve → merge.
- Inline review comments tied to an exact line of a diff.
- Why GitHub refuses to let you approve your own pull request — and what that
  means for the two-account model.
- The admin escape hatch, and the difference between classic branch protection
  and a ruleset.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Open a follow-up pull request

Lab 01 merged its pull request, so that PR is closed and can no longer be
reviewed or merged — `gh pr review` and `gh pr merge` both refuse it
("Pull request is not open"). Push a follow-up commit onto the **Lab 01 branch**
(`feat/42-export-report`) and open a **new** pull request from it. This is the
PR you will review.

### 2. You are the author

The follow-up commit introduces a tax-rounding bug: change `Math.round(...)` to
`Math.floor(...)` in `src/domain/tax.ts`. Commit and push it to
`feat/42-export-report` before you open the PR below.

```bash
git switch feat/42-export-report
# change Math.round to Math.floor in src/domain/tax.ts
git add src/domain/tax.ts
git commit -m "fix: adjust tax rounding"
git push origin feat/42-export-report

gh pr create --repo "$REPO_SLUG" --base main --head feat/42-export-report \
  --title "[Lab 04] Fix the tax rounding"
```

### 3. You are the reviewer

Switch accounts:

```bash
gh auth switch --user "$TEACHME"
```

Or run a single command as the teammate without switching:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr view <n> --repo "$REPO_SLUG"
```

Read the diff (`gh pr diff --repo "$REPO_SLUG"`, `gh pr view <n> --repo "$REPO_SLUG"`).
Leave an **inline review comment on the exact line** — in the web UI, or via
the API:

```bash
gh api --method POST "repos/$REPO_SLUG/pulls/<n>/comments" \
  -f body="Math.floor drops a cent here — this should round." \
  -f commit_id="$(gh pr view <n> --repo "$REPO_SLUG" --json headRefOid --jq .headRefOid)" \
  -f path=src/domain/tax.ts -f line=<line> -F side=RIGHT
```

Then submit a review asking for changes:

```bash
gh pr review <n> --repo "$REPO_SLUG" --request-changes --body "Tax rounding is wrong; please restore Math.round and add a test."
```

### 4. The author responds

Switch back to your own account (`gh auth switch --user "$GITHUB_USER"`). Reply
in the thread. Push a fix commit that restores correct rounding, and add a test
that fails without the fix.

### 5. The reviewer approves

As the teammate:

```bash
gh pr review <n> --repo "$REPO_SLUG" --approve --body "Looks good now."
```

Watch the merge button transition. Then merge (as yourself):

```bash
gh pr merge <n> --repo "$REPO_SLUG"
```

### 6. Learn the rule

Try `gh pr review <n> --repo "$REPO_SLUG" --approve` as the author. GitHub
rejects it. Read the error and explain, in one sentence, why the platform
enforces this and what that implies for a team of one.

### 7. Learn the escape hatch

Before Lab 05 replaces branch protection with a ruleset, try the admin merge on
a **throwaway PR** (not the Lab 04 PR):

```bash
gh pr merge <n> --repo "$REPO_SLUG" --admin
```

On **classic branch protection** (create a rule on `main` in Settings →
Branches if you have not already) an admin merge is **allowed**, and the bypass
is recorded — you will hunt for it in Lab 12. Remember the difference Lab 05
shows you: once the classic protection is replaced by a *ruleset*, the same
command is **rejected**, because a ruleset applies to administrators too, and
the only exemptions are the actors listed in `bypass_actors`.

### 8. Produce the artifact

Write `docs/runbooks/review-policy.md`: who reviews what, what "request changes"
obliges the author to do, and who may bypass the gate. End it with:

```html
<!-- produced-by: Lab 04 — code-review -->
```

Then commit it and push it to `main` — the verifier reads it from GitHub, not
from your working tree.

## Success criteria

- A merged PR exists with at least one `CHANGES_REQUESTED` review followed by
  an `APPROVED` review from the teammate.
- `docs/runbooks/review-policy.md` is on `main` with a
  `<!-- produced-by: Lab 04 — code-review -->` footer.

Check your work:

```bash
bash curriculum/labs/04-code-review/verify.sh
```

## What this solves

*Enforceability.* Review becomes a gate with a state machine, not a favour
someone waves through because they are senior or in a hurry.

## Enterprise reality

GHE adds required reviewers per path, dismiss-stale-reviews-on-push, and a
**merge queue** that re-tests each PR against the current `main` before merging
it. The merge queue is the most important Enterprise-only feature here: it
fixes "the PR was green when it was opened, but `main` moved underneath it."

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
