> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 05 — Make the rules real

**Scenario.** A senior engineer pushed straight to `main` last night and broke
the build. Make that impossible.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 04

## What you will practise

- **Rulesets as code**: policy committed to git, reviewable like any artifact.
- Testing each wall: direct push, force push, branch deletion, `--admin` merge,
  non-conventional commit messages.
- The difference between rulesets and legacy branch protection — and why push
  restrictions still need branch protection.
- Ruleset **bypass lists**, and the **aggregation rule** (the most restrictive
  rule wins).
- The Enterprise wall: org-wide rulesets refused on the Free plan, and the
  script-based pattern that stands in for them.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Write and apply the ruleset as code

Write `.github/rulesets/main.json`:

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
        "required_status_checks": [{ "context": "verify" }, { "context": "pr-title" }]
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

Version it in git: the policy is reviewable like any other artifact. Apply it:

```bash
gh api --method POST "repos/$REPO_SLUG/rulesets" --input .github/rulesets/main.json
```

If the API rejects `required_review_thread_resolution` or
`require_last_push_approval`, remove that one key and note the rejection in your
runbook — API shapes change.

### 2. Test each wall

- `git push origin main` → rejected. Read the error; note the bypass hint.
- Attempt `git push --force origin main` → rejected by the `non_fast_forward`
  rule. (Attempt it on a scratch branch or in a throwaway clone; do not run it
  against the lab repository.)
- Delete a merged branch → rejected — but only for the branches this ruleset
  targets. The `deletion` rule is scoped to them, so deleting a *feature*
  branch is blocked by neither this ruleset nor branch protection. To delete
  feature branches on merge, turn on the repository setting instead:
  `gh api --method PATCH "repos/$REPO_SLUG" -F delete_branch_on_merge=true`.
- `gh pr merge <n> --admin` → **still rejected.** A ruleset applies to
  administrators too — there is no admin bypass on a ruleset. The only
  exemptions are the actors you list in `bypass_actors`, and that list is empty
  right now. Note the difference from classic branch protection, which has an
  "include administrators" toggle: there, `--admin` *would* bypass the gate,
  and the bypass would be recorded in the audit log.
- Push a commit whose message does not match the pattern → rejected.

### 3. Restrict who can push

Rulesets cannot express "only these actors may push", so use branch protection
for that. Write `.github/rulesets/main-branch-protection.json`:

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

Apply it:

```bash
gh api --method PUT "repos/$REPO_SLUG/branches/main/protection" \
  --input .github/rulesets/main-branch-protection.json
```

Then try to push as the teammate (who is in `team-core` only) → rejected.
**Notice why this works at all:** push restrictions work in public repositories
owned by a *GitHub Free organization*. A personal-account repository on the
Free plan cannot do this. The org transfer in Lab 00 is what unlocked it.

### 4. Bypass lists

Add the teammate (`$TEACHME`) to the `main` ruleset's `bypass_actors`, then
exercise the bypass. Note the docs rule: *actors may only be added to bypass
lists when the repository belongs to an organization*. Again, only possible
because the repository is in the org. **Every bypass is recorded** — Lab 12
will prove it.

Changing a ruleset is a read-modify-write, not a patch: `PUT` replaces the
whole body, so fetch the current ruleset, edit it, and send it back.

### 5. The aggregation rule — the trap that costs you a 23:40 incident

Create `.github/rulesets/hotfix.json` targeting `hotfix/**` with looser
settings:

```json
{
  "name": "hotfix-track",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/heads/hotfix/**"], "exclude": [] } },
  "rules": [{ "type": "non_fast_forward" }]
}
```

Apply it with `gh api --method POST "repos/$REPO_SLUG/rulesets" --input .github/rulesets/hotfix.json`.

**Predict, then verify**, what happens to a PR from `hotfix/x` → `main`:

> A ruleset targeting `hotfix/**` governs pushes to the hotfix branch and PRs
> **into** hotfix branches. It does **not** relax the rules on `main`.
> Rulesets have no priority: all applicable rules aggregate, and **the most
> restrictive wins**. A looser ruleset can never relax a stricter one.

Lab 09 opens this exact trap at 23:40.

### 6. See the Enterprise wall

Try to create an org-wide ruleset:

```bash
gh api --method POST "orgs/$ORG/rulesets" --input .github/rulesets/main.json
```

Read the refusal. Org-wide rulesets are a Team/Enterprise feature. Then
demonstrate the pattern the Enterprise feature automates: one ruleset JSON,
applied to every repository by a script. Write
`curriculum/scripts/apply-rulesets.sh` that takes a ruleset file and a list of
repositories and applies it to each.

### 7. Contrast with branch protection

Read what rulesets do that branch protection cannot: pattern matching with
`fnmatch`, multiple rulesets applying to the same branch simultaneously,
commit-metadata rules, and tiering enforcement on/off without deleting the
ruleset. (Only *one* branch protection rule can apply at a time — that
restriction does not apply to rulesets.)

### 8. Produce the artifact

Write `docs/runbooks/branch-policy.md`: what the rules are, why they exist, who
may bypass them, and how to request an exception. End it with:

```html
<!-- produced-by: Lab 05 — branch-rules -->
```

Commit the ruleset files, the script and the runbook, and merge them through a
pull request so they are subject to the very rules they describe.

## Success criteria

- Two rulesets exist: one targeting the default branch, one targeting
  `hotfix/**`.
- The default-branch ruleset has a `pull_request` rule, a
  `required_status_checks` rule and a `commit_message_pattern` rule.
- Branch protection restricts pushes to `team-platform`.
- `curriculum/scripts/apply-rulesets.sh` exists.
- `docs/runbooks/branch-policy.md` exists with a
  `<!-- produced-by: Lab 05 — branch-rules -->` footer.

Check your work:

```bash
bash curriculum/labs/05-branch-rules/verify.sh
```

## What this solves

*Enforceability.* "Don't push to `main`" stops being a convention that breaks
under deadline pressure and becomes a platform rule that holds for everyone
equally.

## Enterprise reality

On GHE, org-wide rulesets can be made **required**, so a critical repository
cannot opt out. That is the platform-level "you cannot leave this policy
behind".

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
